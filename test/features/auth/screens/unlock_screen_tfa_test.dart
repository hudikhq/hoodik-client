import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hoodik_app/core/auth/signature_login_flow.dart';
import 'package:hoodik_app/core/providers.dart';
import 'package:hoodik_app/core/services/preferences.dart';
import 'package:hoodik_app/core/storage/database.dart';
import 'package:hoodik_app/core/theme/hoodik_theme.dart';
import 'package:hoodik_app/features/auth/screens/unlock_screen.dart';
import 'package:hoodik_app/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth_test_helpers.dart';

class _TfaAuth extends FakeAuthService {
  Object? unlockError;
  String? receivedCode;
  bool requireTotp = false;

  @override
  Future<Account> unlockWithPin(
    String accountId,
    String pin, {
    Future<String?> Function({required bool wrongCode})? requestTotp,
  }) async {
    final err = unlockError;
    if (err != null) throw err;
    if (requireTotp) {
      if (requestTotp == null) {
        throw const SignatureLoginException('no totp prompt wired');
      }
      final code = await requestTotp(wrongCode: false);
      receivedCode = code;
      if (code == null || code.isEmpty) {
        throw const SignatureLoginException('Please enter your 2FA code');
      }
    }
    fakeActiveAccount = fakeAccount(id: accountId);
    fakeActiveServer = fakeServer();
    fakeDecryptedPrivateKey = 'PEM';
    return fakeActiveAccount!;
  }
}

void main() {
  group('UnlockScreen signature 2FA', () {
    late _TfaAuth fakeAuth;
    late Preferences prefs;

    setUp(() async {
      fakeAuth = _TfaAuth();
      SharedPreferences.setMockInitialValues({});
      prefs = await Preferences.load();
      final account = fakeAccount(
        id: 'srv_user@test.com',
        pinEncryptedPrivateKey: 'encrypted-hex',
      );
      fakeAuth
        ..defaultPinAccount = account
        ..allAccounts = [account]
        ..allServers = [fakeServer()];
    });

    Widget buildApp() {
      final router = GoRouter(
        initialLocation: '/auth/unlock',
        routes: [
          GoRoute(path: '/', builder: (_, _) => const Text('HOME')),
          GoRoute(
            path: '/auth/unlock',
            builder: (_, _) => const UnlockScreen(),
          ),
        ],
      );

      return ProviderScope(
        overrides: [
          authServiceProvider.overrideWithValue(fakeAuth),
          preferencesProvider.overrideWithValue(prefs),
        ],
        child: MaterialApp.router(
          theme: HoodikTheme.dark(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      );
    }

    testWidgets('asks for a 2FA code when unlock requires one', (tester) async {
      fakeAuth.requireTotp = true;

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(EditableText), '4242');
      await tester.tap(find.text('Unlock'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('tfaCodeField')), findsOneWidget);
      expect(
        find.text('Two-factor authentication code required'),
        findsOneWidget,
      );

      await tester.enterText(find.byKey(const Key('tfaCodeField')), '654321');
      await tester.tap(find.text('Unlock'));
      await tester.pumpAndSettle();

      expect(fakeAuth.receivedCode, '654321');
      expect(find.text('HOME'), findsOneWidget);
    });

    testWidgets('shows the password-login message for an inactive account', (
      tester,
    ) async {
      fakeAuth.unlockError = const SignatureLoginException(
        'Invalid email or password',
      );

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(EditableText), '4242');
      await tester.tap(find.text('Unlock'));
      await tester.pumpAndSettle();

      expect(find.text('Invalid email or password'), findsOneWidget);
      expect(find.text('Wrong PIN or authentication failed'), findsNothing);
    });
  });
}
