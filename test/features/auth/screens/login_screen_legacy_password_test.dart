import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoodik_app/core/api/api_client.dart';
import 'package:hoodik_app/core/auth/auth_service.dart';
import 'package:hoodik_app/core/auth/secure_pin_storage.dart';
import 'package:hoodik_app/core/providers.dart';
import 'package:hoodik_app/core/services/preferences.dart';
import 'package:hoodik_app/core/storage/database.dart';
import 'package:hoodik_app/core/theme/hoodik_theme.dart';
import 'package:hoodik_app/features/auth/screens/add_server_screen.dart'
    show selectedServerProvider;
import 'package:hoodik_app/features/auth/screens/login_screen.dart';
import 'package:hoodik_app/l10n/generated/app_localizations.dart';
import 'package:hoodik_app/src/rust/frb_generated.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _body =
    'This server asks for the older sign-in method, which sends your password to the server. Continue only if this account was created before Hoodik 2.0.';

class _ScriptedAuth extends Fake implements AuthClient {
  final List<({String email, String password, String? token})> passwordLogins =
      [];
  int startCalls = 0;

  /// HTTP error thrown by each confirmed password login, in order.
  final List<DioException> errors;

  _ScriptedAuth(this.errors);

  @override
  Future<Map<String, dynamic>> loginStart({
    required String email,
    required String credentialRequest,
  }) async {
    startCalls++;
    return const {'method': 'password'};
  }

  @override
  Future<AuthResponse> login({
    required String email,
    required String password,
    String? token,
  }) async {
    passwordLogins.add((email: email, password: password, token: token));
    throw errors[passwordLogins.length - 1];
  }
}

class _FakeApiClient extends Fake implements ApiClient {
  _FakeApiClient(this._auth);

  final _ScriptedAuth _auth;

  @override
  AuthClient get auth => _auth;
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

DioException _httpError(String message) {
  final request = RequestOptions(path: '/api/auth/login');
  return DioException(
    requestOptions: request,
    response: Response(
      requestOptions: request,
      statusCode: 401,
      data: {'message': message},
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late Server server;
  late _ScriptedAuth auth;
  late Preferences prefs;

  setUpAll(() async => RustLib.init());

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await Preferences.load();
    db = AppDatabase.forTesting(NativeDatabase.memory());
    server = await db.insertServer(
      ServersCompanion.insert(
        id: 's1',
        url: 'https://example.com',
        name: 'Test',
      ),
    );
  });

  tearDown(() async => db.close());

  Future<void> pumpLogin(WidgetTester tester) async {
    final service = AuthService(
      db,
      _FakePinStorage(),
      clientFactory: ({required String baseUrl, String? accountId}) async =>
          _FakeApiClient(auth),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authServiceProvider.overrideWithValue(service),
          selectedServerProvider.overrideWith((ref) => server),
          preferencesProvider.overrideWithValue(prefs),
        ],
        child: MaterialApp(
          theme: HoodikTheme.dark(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const LoginScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('emailField')),
        matching: find.byType(EditableText),
      ),
      'user@example.com',
    );
    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('passwordField')),
        matching: find.byType(EditableText),
      ),
      'secret',
    );
  }

  Future<void> tapSignIn(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('signInButton')));
    await tester.pumpAndSettle();
  }

  testWidgets('cancel returns to the form and does not send the password', (
    tester,
  ) async {
    auth = _ScriptedAuth(const <DioException>[]);

    await pumpLogin(tester);
    await tapSignIn(tester);

    expect(find.text(_body), findsOneWidget);
    expect(auth.startCalls, 1);
    expect(auth.passwordLogins, isEmpty);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text(_body), findsNothing);
    expect(find.byKey(const Key('emailField')), findsOneWidget);
    expect(find.text('user@example.com'), findsOneWidget);
    expect(auth.passwordLogins, isEmpty);
    expect(auth.startCalls, 1);
  });

  testWidgets(
    'continue keeps the choice through the 2FA retry and then shows the usual error',
    (tester) async {
      auth = _ScriptedAuth([
        _httpError('two_factor_required'),
        _httpError('invalid_credentials'),
      ]);

      await pumpLogin(tester);
      await tapSignIn(tester);
      expect(find.text(_body), findsOneWidget);
      expect(auth.passwordLogins, isEmpty);

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.text(_body), findsNothing);
      expect(
        find.text('Two-factor authentication code required'),
        findsOneWidget,
      );
      expect(auth.passwordLogins, [
        (email: 'user@example.com', password: 'secret', token: null),
      ]);

      await tester.enterText(find.byType(EditableText).last, '654321');
      await tapSignIn(tester);

      expect(find.text(_body), findsNothing);
      expect(find.text('Invalid email or password'), findsOneWidget);
      expect(auth.passwordLogins, [
        (email: 'user@example.com', password: 'secret', token: null),
        (email: 'user@example.com', password: 'secret', token: '654321'),
      ]);
    },
  );
}
