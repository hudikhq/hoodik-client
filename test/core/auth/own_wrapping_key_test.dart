import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoodik_app/core/api/api_client.dart';
import 'package:hoodik_app/core/auth/auth_service.dart';
import 'package:hoodik_app/core/auth/own_wrapping_key.dart';
import 'package:hoodik_app/core/auth/secure_pin_storage.dart';
import 'package:hoodik_app/core/crypto/crypto_service.dart';
import 'package:hoodik_app/core/crypto/device_key_vault.dart';
import 'package:hoodik_app/core/storage/database.dart';
import 'package:hoodik_app/core/storage/hardware_key_store.dart';
import 'package:hoodik_app/src/rust/api.dart' as rust;
import 'package:hoodik_app/src/rust/frb_generated.dart';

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

class _FixedPinStorage extends SecurePinStorage {
  _FixedPinStorage(this._pin) : super.forTesting(const FlutterSecureStorage());
  final String? _pin;
  @override
  Future<String?> read(String accountId) async => _pin;
  @override
  Future<bool> has(String accountId) async => _pin != null;
  @override
  Future<void> delete(String accountId) async {}
}

class _CountingAuth extends Fake implements AuthClient {
  _CountingAuth(this.self);
  final AuthResponse Function() self;
  int gets = 0;

  @override
  Future<AuthResponse> getSelf() async {
    gets++;
    return self();
  }
}

class _FakeApiClient extends Fake implements ApiClient {
  _FakeApiClient(this._auth);
  final _CountingAuth _auth;
  @override
  AuthClient get auth => _auth;
  @override
  bool useHeaderAuth = false;
  @override
  void Function()? onSessionExpired;
  @override
  void Function(String jwt, String refresh)? onTokensUpdated;
  @override
  Future<bool> get hasSession async => true;
  @override
  void updateSessionExpiry(AuthResponse authResp) {}
  @override
  void startSessionRefreshTimer() {}
  @override
  void stopSessionRefreshTimer() {}
  @override
  Future<void> logout() async {}
}

/// CRLF plus a blank line. The decoded body is unchanged.
String _loosened(String pem) {
  final lines = pem.replaceAll('\r\n', '\n').split('\n');
  return '${lines.first}\r\n\r\n${lines.skip(1).join('\r\n')}';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async => await RustLib.init());

  const crypto = CryptoService();
  const pin = '246810';
  const accountId = 's1_u1';

  late AppDatabase db;
  late _MemKeyStore store;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    store = _MemKeyStore();
    await db.insertServer(
      ServersCompanion(
        id: const Value('s1'),
        url: const Value('https://example.com'),
        name: const Value('Test'),
      ),
    );
    await db.insertAccount(
      AccountsCompanion(
        id: const Value(accountId),
        serverId: const Value('s1'),
        userId: const Value('u1'),
        email: const Value('u1@test.io'),
        isActive: const Value(true),
      ),
    );
  });

  tearDown(() async => await db.close());

  AuthResponse response({String? pubkey, String? wrapping}) => AuthResponse(
    user: {
      'id': 'u1',
      'email': 'u1@test.io',
      'pubkey': ?pubkey,
      'wrapping_pubkey': ?wrapping,
    },
    session: SessionInfo.fromJson(const {'expires_at': 2000000000}),
  );

  Future<({AuthService service, _CountingAuth auth})> signIn({
    required String identityPrivate,
    String? wrappingPrivate,
    required String publicKey,
    String? wrappingPublicKey,
    required AuthResponse Function() self,
    bool unlock = true,
  }) async {
    await db.updateAccountPublicKeys(
      accountId,
      publicKey: publicKey,
      wrappingPublicKey: wrappingPublicKey,
    );
    final auth = _CountingAuth(self);
    final service = AuthService(
      db,
      _FixedPinStorage(unlock ? pin : null),
      deviceKeyVault: DeviceKeyVault(keychain: store, crypto: crypto),
      clientFactory: ({required String baseUrl, String? accountId}) async =>
          _FakeApiClient(auth),
    );
    if (unlock) {
      await service.setupPin(
        accountId,
        identityPrivate,
        pin,
        wrappingPrivateKeyPem: wrappingPrivate,
      );
    }
    expect(await service.switchAccount(accountId), isTrue);
    return (service: service, auth: auth);
  }

  test('matching wrapping key is returned, including loosened PEM', () async {
    final identity = crypto.generateEd25519KeyPair();
    final wrapping = crypto.generateWrappingKeyPair();
    final signed = await signIn(
      identityPrivate: identity.privatePem,
      wrappingPrivate: wrapping.privatePem,
      publicKey: identity.publicPem,
      wrappingPublicKey: _loosened(wrapping.publicPem),
      self: () =>
          response(pubkey: identity.publicPem, wrapping: wrapping.publicPem),
    );

    final derived = await signed.service.ownWrappingPublicKey();
    expect(derived, wrapping.publicPem);
    expect(signed.auth.gets, 1);

    final fileKey = Uint8List.fromList(List<int>.generate(32, (i) => i + 1));
    final blob = crypto.wrappingWrap(
      fileKey: fileKey,
      recipientPublicPem: derived!,
    );
    expect(
      crypto.wrappingUnwrap(blob: blob, privatePem: wrapping.privatePem),
      fileKey,
    );

    expect(await signed.service.ownWrappingPublicKey(), derived);
    expect(signed.auth.gets, 1);
  });

  test('one refresh repairs a stale row and later calls stay local', () async {
    final identity = crypto.generateEd25519KeyPair();
    final wrapping = crypto.generateWrappingKeyPair();
    final other = crypto.generateWrappingKeyPair();
    final serverPem = _loosened(wrapping.publicPem);
    final signed = await signIn(
      identityPrivate: identity.privatePem,
      wrappingPrivate: wrapping.privatePem,
      publicKey: identity.publicPem,
      wrappingPublicKey: other.publicPem,
      self: () => response(pubkey: identity.publicPem, wrapping: serverPem),
    );
    Account? pushed;
    signed.service.onAccountUpdated = (account) => pushed = account;

    final derived = await signed.service.ownWrappingPublicKey();
    expect(derived, wrapping.publicPem);
    expect(signed.auth.gets, 2);
    expect(pushed?.wrappingPublicKey, serverPem);
    expect((await db.getAccountById(accountId))!.wrappingPublicKey, serverPem);

    final fileKey = Uint8List.fromList(List<int>.generate(32, (i) => i + 3));
    final blob = crypto.wrappingWrap(
      fileKey: fileKey,
      recipientPublicPem: derived!,
    );
    expect(
      crypto.wrappingUnwrap(blob: blob, privatePem: wrapping.privatePem),
      fileKey,
    );

    expect(await signed.service.ownWrappingPublicKey(), derived);
    expect(signed.auth.gets, 2);
  });

  test('a row that still differs after refresh throws', () async {
    final identity = crypto.generateEd25519KeyPair();
    final wrapping = crypto.generateWrappingKeyPair();
    final other = crypto.generateWrappingKeyPair();
    final signed = await signIn(
      identityPrivate: identity.privatePem,
      wrappingPrivate: wrapping.privatePem,
      publicKey: identity.publicPem,
      wrappingPublicKey: other.publicPem,
      self: () =>
          response(pubkey: identity.publicPem, wrapping: other.publicPem),
    );

    try {
      await signed.service.ownWrappingPublicKey();
      fail('expected a mismatch');
    } on OwnKeyMismatchException catch (e) {
      expect(e.toString(), contains('Sign in again'));
    }
    expect(signed.auth.gets, 2);
  });

  test(
    'legacy RSA account derives its public key from the private key',
    () async {
      final rsa = rust.generateRsaKeypair();
      final signed = await signIn(
        identityPrivate: rsa.privateKeyPem,
        publicKey: rsa.publicKeyPem.replaceAll('\n', '\r\n'),
        self: () => response(pubkey: rsa.publicKeyPem),
      );

      final derived = await signed.service.ownWrappingPublicKey();
      expect(
        derived,
        crypto
            .rsaPublicFromPrivate(privateKeyPem: rsa.privateKeyPem)
            .publicKeyPem,
      );
      expect(signed.auth.gets, 1);
    },
  );

  test('no unlocked private key returns null and does not refresh', () async {
    final signed = await signIn(
      identityPrivate: 'unused',
      publicKey: 'unused-public',
      self: () => response(pubkey: 'unused-public'),
      unlock: false,
    );

    expect(signed.service.decryptedPrivateKey, isNull);
    expect(await signed.service.ownWrappingPublicKey(), isNull);
    expect(signed.auth.gets, 1);
  });
}
