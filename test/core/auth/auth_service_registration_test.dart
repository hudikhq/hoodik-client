import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoodik_app/core/api/api_client.dart';
import 'package:hoodik_app/core/auth/auth_service.dart';
import 'package:hoodik_app/core/auth/opaque_account_memory.dart';
import 'package:hoodik_app/core/auth/secure_pin_storage.dart';
import 'package:hoodik_app/core/storage/database.dart';
import 'package:hoodik_app/core/utils/hex.dart' as hex_utils;
import 'package:hoodik_app/src/rust/frb_generated.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:shared_preferences/shared_preferences.dart';

class _RecordingAuthClient extends Fake implements AuthClient {
  _RecordingAuthClient(this._onRegister);

  final Future<AuthResponse?> Function(String? locale) _onRegister;
  final List<String?> receivedLocales = [];

  @override
  Future<String> signupRegisterStart({
    required String email,
    required String registrationRequest,
  }) async {
    final basepoint = hex_utils.hexDecode(
      'e2f2ae0a6abc4e71a884a961c500515f58e30b6aa582dd8db6a65945e08d2d76',
    );
    return base64Encode([...basepoint, ...basepoint]);
  }

  @override
  Future<AuthResponse?> register({
    required String email,
    required String pubkey,
    required String wrappingPubkey,
    required String fingerprint,
    required String encryptedPrivateKey,
    required String opaqueRegistrationUpload,
    String? secret,
    String? token,
    String? invitationId,
    String? locale,
  }) {
    receivedLocales.add(locale);
    return _onRegister(locale);
  }
}

class _FakeApiClient extends Fake implements ApiClient {
  _FakeApiClient(this._auth);

  final _RecordingAuthClient _auth;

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

DioException _badRequest(Map<String, dynamic> data, {int status = 400}) {
  final req = RequestOptions(path: '/api/auth/register');
  return DioException(
    requestOptions: req,
    type: DioExceptionType.badResponse,
    response: Response<dynamic>(
      requestOptions: req,
      statusCode: status,
      data: data,
    ),
  );
}

AuthResponse _okAuthResponse() => AuthResponse(
  user: const {
    'id': 'u1',
    'email': 'user@example.com',
    'security_version': 1,
    'key_type': 'curve25519',
  },
);

void main() {
  late AppDatabase db;
  late Server server;
  String? previousLocale;

  setUpAll(() async {
    await RustLib.init();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    previousLocale = Intl.defaultLocale;
    db = AppDatabase.forTesting(NativeDatabase.memory());
    server = await db.insertServer(
      ServersCompanion.insert(
        id: 'srv-1',
        name: 'Test Server',
        url: 'https://hoodik.example.test',
      ),
    );
  });

  tearDown(() async {
    Intl.defaultLocale = previousLocale;
    await db.close();
  });

  test(
    'retries once without locale when older server rejects locale with invalid_locale',
    () async {
      Intl.defaultLocale = 'zh_CN';
      final authClient = _RecordingAuthClient((locale) async {
        if (locale != null) {
          throw _badRequest({'message': 'invalid_locale'});
        }
        return _okAuthResponse();
      });
      final service = AuthService(
        db,
        _FakePinStorage(),
        clientFactory: ({required baseUrl, accountId}) async =>
            _FakeApiClient(authClient),
        opaqueAccounts: OpaqueAccountMemory(),
      );

      final account = await service.register(
        server: server,
        email: 'user@example.com',
        password: 'correct horse battery staple',
      );

      expect(account.email, 'user@example.com');
      expect(authClient.receivedLocales, ['zh', null]);
    },
  );

  test('does not retry on other 400 registration errors', () async {
    Intl.defaultLocale = 'zh_CN';
    final authClient = _RecordingAuthClient((_) async {
      throw _badRequest({'message': 'email_already_exists'});
    });
    final service = AuthService(
      db,
      _FakePinStorage(),
      clientFactory: ({required baseUrl, accountId}) async =>
          _FakeApiClient(authClient),
      opaqueAccounts: OpaqueAccountMemory(),
    );

    await expectLater(
      service.register(
        server: server,
        email: 'user@example.com',
        password: 'correct horse battery staple',
      ),
      throwsA(isA<DioException>()),
    );
    expect(authClient.receivedLocales, ['zh']);
  });

  test('does not retry when no locale was sent', () async {
    Intl.defaultLocale = null;
    final authClient = _RecordingAuthClient((_) async {
      throw _badRequest({'message': 'invalid_locale'});
    });
    final service = AuthService(
      db,
      _FakePinStorage(),
      clientFactory: ({required baseUrl, accountId}) async =>
          _FakeApiClient(authClient),
      opaqueAccounts: OpaqueAccountMemory(),
    );

    await expectLater(
      service.register(
        server: server,
        email: 'user@example.com',
        password: 'correct horse battery staple',
      ),
      throwsA(isA<DioException>()),
    );
    expect(authClient.receivedLocales, [null]);
  });
}
