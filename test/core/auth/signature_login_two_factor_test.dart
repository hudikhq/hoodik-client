import 'dart:convert';
import 'dart:typed_data';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoodik_app/core/api/api_client.dart';
import 'package:hoodik_app/core/auth/auth_service.dart';
import 'package:hoodik_app/core/auth/secure_pin_storage.dart';
import 'package:hoodik_app/core/auth/signature_login_flow.dart';
import 'package:hoodik_app/core/crypto/crypto_service.dart';
import 'package:hoodik_app/core/crypto/crypto_service_migration.dart';
import 'package:hoodik_app/core/crypto/device_key_vault.dart';
import 'package:hoodik_app/core/storage/at_rest_cipher.dart';
import 'package:hoodik_app/core/storage/database.dart';
import 'package:hoodik_app/core/storage/hardware_key_store.dart';
import 'package:hoodik_app/features/auth/services/key_login_service.dart';
import 'package:hoodik_app/src/rust/frb_generated.dart';
import 'package:intl/intl.dart';

/// Asks for a TOTP code. [wrongCode] is true when the previous code was rejected.
typedef _Prompt = Future<String?> Function({required bool wrongCode});

class _RecordingAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = [];
  final List<_Reply> replies;
  int _index = 0;

  _RecordingAdapter(this.replies);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final captured = options.copyWith();
    if (requestStream != null) {
      final chunks = <int>[];
      await for (final c in requestStream) {
        chunks.addAll(c);
      }
      if (chunks.isNotEmpty) {
        captured.data = jsonDecode(utf8.decode(chunks));
      }
    }
    requests.add(captured);

    if (_index >= replies.length) {
      throw StateError('unexpected request to ${options.path}');
    }
    final reply = replies[_index++];
    return ResponseBody.fromBytes(
      reply.bytes,
      reply.statusCode,
      headers: reply.headers,
    );
  }

  @override
  void close({bool force = false}) {}
}

class _Reply {
  final int statusCode;
  final List<int> bytes;
  final Map<String, List<String>> headers;

  _Reply(this.statusCode, this.bytes, this.headers);

  factory _Reply.json(Map<String, dynamic> body, {int status = 200}) {
    return _Reply(status, utf8.encode(jsonEncode(body)), {
      'content-type': ['application/json'],
    });
  }
}

class _MemKeyStore extends HardwareKeyStore {
  _MemKeyStore() : super.withStorage(const FlutterSecureStorage());
  final Map<String, String> entries = {};
  @override
  Future<String?> read(String key) async => entries[key];
  @override
  Future<void> write(String key, String value) async => entries[key] = value;
  @override
  Future<void> delete(String key) async => entries.remove(key);
}

class _NoPin extends SecurePinStorage {
  _NoPin() : super.forTesting(const FlutterSecureStorage());
}

class _AdoptAuth extends AuthService {
  _AdoptAuth(AppDatabase db) : super(db, _NoPin());

  @override
  Future<bool> switchAccount(String accountId) async => true;
}

/// Returns a fixed private key so the unlock test does not run Argon2.
class _FixedVault extends DeviceKeyVault {
  _FixedVault(this.plaintext) : super(keychain: _MemKeyStore());

  final String plaintext;

  @override
  Future<UnwrappedBundle> unwrapBundle(
    String accountId,
    String pin,
    String encryptedHex,
  ) async {
    return (plaintext: plaintext, wasLegacy: false);
  }
}

Map<String, dynamic> _authOk({String email = 'user@test.io'}) => {
  'user': {'id': 'u1', 'email': email, 'fingerprint': 'fp', 'pubkey': 'PUB'},
  'session': {'expires_at': 2000000000},
};

_Reply _error(String message) => _Reply.json({'message': message}, status: 401);

Map<String, dynamic> _body(RequestOptions request) {
  final data = request.data;
  expect(data, isA<Map>(), reason: 'body was ${request.data}');
  return (data as Map).cast<String, dynamic>();
}

String _header(RequestOptions request, String name) {
  for (final entry in request.headers.entries) {
    if (entry.key.toLowerCase() == name.toLowerCase()) {
      final value = entry.value;
      if (value is List) return value.join('; ');
      return value?.toString() ?? '';
    }
  }
  return '';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async => await RustLib.init());

  const crypto = CryptoService();

  setUp(() {
    Intl.defaultLocale = 'en';
  });

  group('recovery key signature login', () {
    late AppDatabase db;
    late Server server;
    late String material;

    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      server = await db.insertServer(
        ServersCompanion.insert(
          id: 's1',
          url: 'https://example.test',
          name: 'Test',
        ),
      );
      final ed = crypto.generateEd25519KeyPair();
      material = encodeKeyBundle(
        identity: ed.privatePem,
        wrapping:
            '-----BEGIN HOODIK WRAPPING PRIVATE KEY-----\n'
            'AQID\n'
            '-----END HOODIK WRAPPING PRIVATE KEY-----\n',
      );
    });

    tearDown(() async => db.close());

    Future<
      ({KeyLoginService service, _RecordingAdapter adapter, List<int> probes})
    >
    open(List<_Reply> replies) async {
      final adapter = _RecordingAdapter(replies);
      final probe = ApiClient.createTemporary(baseUrl: server.url);
      probe.dio.httpClientAdapter = adapter;
      final probes = <int>[0];
      final service = KeyLoginService(
        authService: _AdoptAuth(db),
        crypto: crypto,
        db: db,
        createProbeClient: ({required String baseUrl}) {
          probes[0]++;
          expect(baseUrl, server.url);
          return probe;
        },
        createAccountClient:
            ({required String baseUrl, String? accountId}) async =>
                ApiClient.createTemporary(baseUrl: baseUrl),
      );
      return (service: service, adapter: adapter, probes: probes);
    }

    _Prompt script(List<bool> seen, List<String?> codes) {
      return ({required bool wrongCode}) async {
        seen.add(wrongCode);
        return codes[seen.length - 1];
      };
    }

    test('old server: success without a token and without a session', () async {
      final env = await open([_Reply.json(_authOk())]);
      final seen = <bool>[];

      final keys = await env.service.login(
        server: server,
        material: material,
        requestTotp: script(seen, const []),
      );

      expect(keys.identity, contains('PRIVATE KEY'));
      expect(seen, isEmpty);
      expect(env.probes.single, 1);
      final request = env.adapter.requests.single;
      expect(request.path, '/api/auth/signature');
      expect(_body(request).containsKey('token'), isFalse);
      expect(_header(request, 'cookie').contains('hoodik_session'), isFalse);
      expect(_header(request, 'authorization'), isEmpty);
    });

    test(
      'new server: two_factor_required prompts, then retries with a token and a new nonce',
      () async {
        final env = await open([
          _error('two_factor_required'),
          _Reply.json(_authOk()),
        ]);
        final seen = <bool>[];

        await env.service.login(
          server: server,
          material: material,
          requestTotp: script(seen, const ['654321']),
        );

        expect(seen, [false]);
        expect(env.probes.single, 1);
        expect(env.adapter.requests, hasLength(2));
        final first = _body(env.adapter.requests[0]);
        final second = _body(env.adapter.requests[1]);
        expect(first.containsKey('token'), isFalse);
        expect(second['token'], '654321');
        expect(second['nonce'], isNot(first['nonce']));
        expect(second['signature'], isNot(first['signature']));
        expect(env.adapter.requests[1].path, '/api/auth/signature');
      },
    );

    test(
      'a wrong code asks again, and the next try carries the new code',
      () async {
        final env = await open([
          _error('two_factor_required'),
          _error('invalid_otp_token'),
          _Reply.json(_authOk()),
        ]);
        final seen = <bool>[];

        await env.service.login(
          server: server,
          material: material,
          requestTotp: script(seen, const ['000000', '111111']),
        );

        expect(seen, [false, true]);
        expect(env.adapter.requests, hasLength(3));
        final bodies = env.adapter.requests.map(_body).toList();
        expect(bodies[0].containsKey('token'), isFalse);
        expect(bodies[1]['token'], '000000');
        expect(bodies[2]['token'], '111111');
        expect(bodies[1]['nonce'], isNot(bodies[0]['nonce']));
        expect(bodies[2]['nonce'], isNot(bodies[1]['nonce']));
      },
    );

    test(
      'cancelling after a wrong code surfaces the invalid-code message',
      () async {
        final env = await open([
          _error('two_factor_required'),
          _error('invalid_otp_token'),
        ]);
        final seen = <bool>[];

        await expectLater(
          env.service.login(
            server: server,
            material: material,
            requestTotp: script(seen, const ['000000', null]),
          ),
          throwsA(
            isA<KeyLoginException>().having(
              (e) => e.message,
              'message',
              'Invalid two-factor code',
            ),
          ),
        );
        expect(seen, [false, true]);
      },
    );

    test('inactive_account uses the password-login message', () async {
      final env = await open([_error('inactive_account')]);
      final seen = <bool>[];

      await expectLater(
        env.service.login(
          server: server,
          material: material,
          requestTotp: script(seen, const []),
        ),
        throwsA(
          isA<KeyLoginException>().having(
            (e) => e.message,
            'message',
            'Invalid email or password',
          ),
        ),
      );
      expect(seen, isEmpty);
    });

    test('any other 401 is still an unrecognized key', () async {
      final env = await open([_error('invalid_signature')]);
      final seen = <bool>[];

      await expectLater(
        env.service.login(
          server: server,
          material: material,
          requestTotp: script(seen, const []),
        ),
        throwsA(
          isA<KeyLoginException>().having(
            (e) => e.message,
            'message',
            'The server did not recognize this key',
          ),
        ),
      );
      expect(seen, isEmpty);
    });
  });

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
