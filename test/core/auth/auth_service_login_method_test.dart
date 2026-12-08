import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoodik_app/core/api/api_client.dart';
import 'package:hoodik_app/core/auth/auth_service.dart';
import 'package:hoodik_app/core/auth/login_errors.dart';
import 'package:hoodik_app/core/auth/opaque_account_memory.dart';
import 'package:hoodik_app/core/auth/secure_pin_storage.dart';
import 'package:hoodik_app/core/crypto/crypto_service.dart';
import 'package:hoodik_app/core/storage/database.dart';
import 'package:hoodik_app/src/rust/api.dart' as rust;
import 'package:hoodik_app/src/rust/frb_generated.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/legacy_pin.dart';

const _email = 'User@Example.com';
const _password = 'correct horse battery staple';

class _RecordingAuth extends Fake implements AuthClient {
  Map<String, dynamic>? startBody;
  Object? startError;
  final List<({String email, String password, String? token})> passwordLogins =
      [];
  int finishCalls = 0;
  int migrationKeyCalls = 0;
  late AuthResponse loginResponse = _session();

  @override
  Future<Map<String, dynamic>> loginStart({
    required String email,
    required String credentialRequest,
  }) async {
    final error = startError;
    if (error != null) throw error;
    return startBody!;
  }

  @override
  Future<AuthResponse> login({
    required String email,
    required String password,
    String? token,
  }) async {
    passwordLogins.add((email: email, password: password, token: token));
    return loginResponse;
  }

  @override
  Future<AuthResponse> loginFinishOpaque({
    required String loginId,
    required String credentialFinalization,
    String? token,
  }) async {
    finishCalls++;
    return loginResponse;
  }

  @override
  Future<MigrationKeysResponse> migrationKeys({
    int offset = 0,
    int limit = 500,
  }) async {
    migrationKeyCalls++;
    throw StateError('stop migration');
  }
}

class _FakeApiClient extends Fake implements ApiClient {
  _FakeApiClient(this._auth);

  final _RecordingAuth _auth;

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
}

class _FakePinStorage extends SecurePinStorage {
  _FakePinStorage() : super.forTesting(const FlutterSecureStorage());

  @override
  Future<String?> read(String accountId) async => null;

  @override
  Future<bool> has(String accountId) async => false;

  @override
  Future<void> delete(String accountId) async {}
}

/// Skips the real OPAQUE finish, which needs a server credential response.
class _FixedOpaqueFinish extends OpaqueLoginCrypto {
  @override
  rust.OpaqueLoginFinish finish({
    required CryptoService crypto,
    required String loginState,
    required String credentialResponse,
    required Uint8List password,
    required int mCost,
    required int tCost,
    required int pCost,
  }) {
    return rust.OpaqueLoginFinish(
      finalization: 'finalization',
      sessionKey: 'session',
      exportKey: base64Encode(List<int>.filled(32, 7)),
    );
  }
}

AuthResponse _session({Map<String, dynamic>? user}) {
  return AuthResponse(
    user: {
      'id': 'u1',
      'email': _email.toLowerCase(),
      'security_version': 1,
      ...?user,
    },
    session: SessionInfo.fromJson(const {'expires_at': 2000000000}),
  );
}

Map<String, dynamic> _opaque({
  Object? loginId = 'login-1',
  Object? credential = 'cred',
  Object? ksf = const {'m_cost': 65536, 't_cost': 3, 'p_cost': 1},
}) {
  return {
    'method': 'opaque',
    'login_id': ?loginId,
    'credential_response': ?credential,
    'ksf': ?ksf,
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late Server server;
  late _RecordingAuth auth;

  setUpAll(() async => RustLib.init());

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase.forTesting(NativeDatabase.memory());
    server = await db.insertServer(
      ServersCompanion.insert(
        id: 's1',
        url: 'https://example.com',
        name: 'Test',
      ),
    );
    auth = _RecordingAuth();
  });

  tearDown(() async => db.close());

  String accountId() => '${server.id}_${_email.toLowerCase()}';

  AuthService service({OpaqueLoginCrypto? opaqueLogin}) {
    return AuthService(
      db,
      _FakePinStorage(),
      opaqueLogin: opaqueLogin ?? const OpaqueLoginCrypto(),
      clientFactory: ({required String baseUrl, String? accountId}) async =>
          _FakeApiClient(auth),
    );
  }

  Future<void> expectNoPassword(Future<void> Function() body) async {
    await body();
    expect(auth.passwordLogins, isEmpty);
  }

  test('an OPAQUE login marks the account remembered', () async {
    auth.startBody = _opaque();
    auth.loginResponse = _session();

    final account = await service(
      opaqueLogin: _FixedOpaqueFinish(),
    ).login(server: server, email: _email, password: _password);

    expect(account.id, accountId());
    expect(auth.finishCalls, 1);
    expect(auth.passwordLogins, isEmpty);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList(OpaqueAccountMemory.storageKey), [accountId()]);
  });

  test(
    'a 404 from login/start is a typed error and sends no password',
    () async {
      auth.startError = const SecureSignInUnsupported();

      await expectNoPassword(() {
        return expectLater(
          service().login(server: server, email: _email, password: _password),
          throwsA(isA<SecureSignInUnsupported>()),
        );
      });
      expect(auth.finishCalls, 0);
    },
  );

  test('a missing or unknown method sends no password', () async {
    for (final body in <Map<String, dynamic>>[
      const {},
      {'method': 'legacy'},
      {'method': 'OPAQUE'},
      {'method': 'password '},
    ]) {
      auth
        ..startBody = body
        ..passwordLogins.clear()
        ..finishCalls = 0;
      await expectNoPassword(() {
        return expectLater(
          service().login(server: server, email: _email, password: _password),
          throwsA(isA<SecureSignInUnsupported>()),
        );
      });
      expect(auth.finishCalls, 0);
    }
  });

  test('opaque with missing or ill-typed fields sends no password', () async {
    final bodies = [
      _opaque(loginId: null),
      _opaque(credential: null),
      _opaque(credential: ''),
      _opaque(ksf: null),
      _opaque(ksf: 'nope'),
      _opaque(ksf: {'m_cost': '65536', 't_cost': 3, 'p_cost': 1}),
      _opaque(loginId: 12),
    ];
    for (final body in bodies) {
      auth
        ..startBody = body
        ..passwordLogins.clear()
        ..finishCalls = 0;
      await expectNoPassword(() {
        return expectLater(
          service().login(server: server, email: _email, password: _password),
          throwsA(isA<SecureSignInUnsupported>()),
        );
      });
      expect(auth.finishCalls, 0);
    }
  });

  test('a remembered account refuses a password method', () async {
    SharedPreferences.setMockInitialValues({
      OpaqueAccountMemory.storageKey: [accountId()],
    });
    auth.startBody = {'method': 'password'};

    for (final allow in [false, true]) {
      auth.passwordLogins.clear();
      await expectNoPassword(() {
        return expectLater(
          service().login(
            server: server,
            email: _email,
            password: _password,
            allowLegacyPassword: allow,
          ),
          throwsA(isA<OpaqueLoginRefused>()),
        );
      });
    }
  });

  test(
    'an unconfirmed password method asks, and does not send the password',
    () async {
      auth.startBody = {'method': 'password'};

      await expectNoPassword(() {
        return expectLater(
          service().login(server: server, email: _email, password: _password),
          throwsA(isA<LegacyPasswordLoginRequired>()),
        );
      });
      expect(auth.migrationKeyCalls, 0);
    },
  );

  test(
    'a confirmed password method logs in and still attempts migration',
    () async {
      auth.startBody = {'method': 'password'};
      auth.loginResponse = _session(
        user: {
          'security_version': 0,
          'encrypted_private_key': legacyPinEncrypt('legacy-key', _password),
        },
      );

      final account = await service().login(
        server: server,
        email: _email,
        password: _password,
        allowLegacyPassword: true,
      );

      expect(account.id, accountId());
      expect(auth.passwordLogins, [
        (email: _email, password: _password, token: null),
      ]);
      expect(auth.migrationKeyCalls, 1);
      expect(auth.finishCalls, 0);
    },
  );

  test(
    'a curve account row is remembered, including after the row is gone',
    () async {
      await db.insertAccount(
        AccountsCompanion.insert(
          id: accountId(),
          serverId: server.id,
          userId: 'u1',
          email: _email.toLowerCase(),
          wrappingPublicKey: const Value('wrap-pub'),
        ),
      );
      auth.startBody = {'method': 'password'};

      await expectNoPassword(() {
        return expectLater(
          service().login(server: server, email: _email, password: _password),
          throwsA(isA<OpaqueLoginRefused>()),
        );
      });

      await db.deleteAccount(accountId());
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList(OpaqueAccountMemory.storageKey), [
        accountId(),
      ]);

      await expectNoPassword(() {
        return expectLater(
          service().login(server: server, email: _email, password: _password),
          throwsA(isA<OpaqueLoginRefused>()),
        );
      });
    },
  );
}
