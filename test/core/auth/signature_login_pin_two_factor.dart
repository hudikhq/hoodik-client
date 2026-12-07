part of 'signature_login_two_factor_test.dart';

void pinUnlockSignatureLoginTests(CryptoService crypto) {
  group('PIN unlock signature login', () {
    late AppDatabase db;
    late String accountId;
    late String privatePem;

    setUp(() async {
      AtRestCipher.instance.resetForTesting();
      await AtRestCipher.instance.ensureInitialized(keychain: _MemKeyStore());
      db = AppDatabase.forTesting(NativeDatabase.memory());
      privatePem = crypto.generateEd25519KeyPair().privatePem;
      await db.insertServer(
        ServersCompanion.insert(
          id: 's1',
          url: 'https://example.test',
          name: 'Test',
        ),
      );
      accountId = 's1_user@test.io';
      await db.insertAccount(
        AccountsCompanion.insert(
          id: accountId,
          serverId: 's1',
          userId: 'u1',
          email: 'user@test.io',
          fingerprint: const Value('fp-1'),
        ),
      );
      await db.storePinEncryptedKey(accountId, 'pin-blob');
    });

    tearDown(() async {
      await db.close();
      AtRestCipher.instance.resetForTesting();
    });

    Future<({AuthService service, _RecordingAdapter adapter, ApiClient client})>
    open({required List<_Reply> replies, required bool headerAuth}) async {
      if (headerAuth) {
        await db.updateServerUseHeaderAuth('s1', true);
        await db.updateHeaderTokens(accountId, 'jwt-1', 'refresh-1');
      }
      final adapter = _RecordingAdapter(replies);
      final client = ApiClient.createTemporary(baseUrl: 'https://example.test');
      await client.cookieJar.saveFromResponse(
        Uri.parse('https://example.test'),
        [Cookie('hoodik_session', 'sess-1')],
      );
      client.dio.httpClientAdapter = adapter;
      final service = AuthService(
        db,
        _NoPin(),
        deviceKeyVault: _FixedVault(privatePem),
        clientFactory: ({required String baseUrl, String? accountId}) async {
          expect(accountId, 's1_user@test.io');
          expect(baseUrl, 'https://example.test');
          return client;
        },
      );
      return (service: service, adapter: adapter, client: client);
    }

    test(
      'sends the persisted session cookie and retries with a fresh nonce when 2FA is required',
      () async {
        final env = await open(
          replies: [_error('two_factor_required'), _Reply.json(_authOk())],
          headerAuth: false,
        );
        final seen = <bool>[];

        final account = await env.service.unlockWithPin(
          accountId,
          '424242',
          requestTotp: ({required bool wrongCode}) async {
            seen.add(wrongCode);
            return '654321';
          },
        );

        expect(account.id, accountId);
        expect(seen, [false]);
        expect(env.adapter.requests, hasLength(2));
        final first = env.adapter.requests[0];
        final second = env.adapter.requests[1];
        expect(_header(first, 'cookie'), contains('hoodik_session=sess-1'));
        expect(_header(second, 'cookie'), contains('hoodik_session=sess-1'));
        expect(_header(first, 'authorization'), isEmpty);
        expect(_body(first).containsKey('token'), isFalse);
        expect(_body(second)['token'], '654321');
        expect(_body(second)['nonce'], isNot(_body(first)['nonce']));
        expect(_body(first)['fingerprint'], 'fp-1');
      },
    );

    test(
      'header-auth unlock sends the persisted tokens and no token on an old server',
      () async {
        final env = await open(
          replies: [_Reply.json(_authOk())],
          headerAuth: true,
        );
        final seen = <bool>[];

        await env.service.unlockWithPin(
          accountId,
          '424242',
          requestTotp: ({required bool wrongCode}) async {
            seen.add(wrongCode);
            return '000000';
          },
        );

        expect(seen, isEmpty);
        final request = env.adapter.requests.single;
        expect(_body(request).containsKey('token'), isFalse);
        expect(_header(request, 'authorization'), 'Bearer jwt-1');
        expect(_header(request, 'x-auth-refresh'), 'refresh-1');
        expect(_header(request, 'cookie'), contains('hoodik_session=sess-1'));
      },
    );

    test(
      'invalid_otp_token and inactive_account are not reported as a bad PIN',
      () async {
        final wrong = await open(
          replies: [_error('two_factor_required'), _error('invalid_otp_token')],
          headerAuth: false,
        );
        await expectLater(
          wrong.service.unlockWithPin(
            accountId,
            '424242',
            requestTotp: ({required bool wrongCode}) async =>
                wrongCode ? null : '000000',
          ),
          throwsA(
            isA<SignatureLoginException>().having(
              (e) => e.message,
              'message',
              'Invalid two-factor code',
            ),
          ),
        );

        final inactive = await open(
          replies: [_error('inactive_account')],
          headerAuth: false,
        );
        await expectLater(
          inactive.service.unlockWithPin(accountId, '424242'),
          throwsA(
            isA<SignatureLoginException>().having(
              (e) => e.message,
              'message',
              'Invalid email or password',
            ),
          ),
        );
      },
    );
  });
}
