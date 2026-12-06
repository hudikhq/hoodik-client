import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoodik_app/core/api/api_client.dart';
import 'package:hoodik_app/core/providers.dart';
import 'package:hoodik_app/core/utils/format.dart' as fmt;
import 'package:hoodik_app/features/admin/screens/admin_user_detail_screen.dart';
import 'package:hoodik_app/l10n/generated/app_localizations.dart';

class _FakeAdminClient extends Fake implements AdminClient {
  _FakeAdminClient(this.detail);

  final AdminUserDetail detail;

  @override
  Future<AdminUserDetail> getUser(String userId) async => detail;

  @override
  Future<Paginated<AdminSession>> listSessions({
    String? userId,
    bool withExpired = false,
    int limit = 15,
    int offset = 0,
  }) async {
    return Paginated(data: [], total: 0);
  }
}

class _FakeApiClient extends Fake implements ApiClient {
  _FakeApiClient(this._admin);

  final AdminClient _admin;

  @override
  AdminClient get admin => _admin;
}

Map<String, dynamic> _userJson() => {
  'id': 'u1',
  'email': 'user@test.com',
  'created_at': 0,
  'updated_at': 0,
};

void main() {
  Future<void> pump(WidgetTester tester, Map<String, dynamic> json) async {
    final detail = AdminUserDetail.fromJson(json);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(
            _FakeApiClient(_FakeAdminClient(detail)),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const AdminUserDetailScreen(userId: 'u1'),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  void expectNoMimeText() {
    expect(find.text('image/jpeg'), findsNothing);
    expect(find.text('image/png'), findsNothing);
    expect(find.text('video/mp4'), findsNothing);
    expect(find.text('text/plain'), findsNothing);
    expect(find.text('application/pdf'), findsNothing);
    expect(find.text('all'), findsNothing);
    expect(find.textContaining('image/'), findsNothing);
    expect(find.textContaining('video/'), findsNothing);
  }

  testWidgets('old per-mime payload renders totals only', (tester) async {
    await pump(tester, {
      'user': _userJson(),
      'stats': [
        {'mime': 'image/jpeg', 'size': 1000, 'count': 5},
        {'mime': 'video/mp4', 'size': 2000, 'count': 3},
        {'mime': 'text/plain', 'size': 500, 'count': 10},
      ],
    });

    expect(
      find.textContaining('STORAGE (${fmt.formatBytes(3500)}'),
      findsOneWidget,
    );
    expect(find.text('Total size'), findsOneWidget);
    expect(find.text(fmt.formatBytes(3500)), findsOneWidget);
    expect(find.text('18 files'), findsOneWidget);
    expect(find.text('No files'), findsNothing);
    expectNoMimeText();
  });

  testWidgets('new aggregate payload renders explicit totals, not the row', (
    tester,
  ) async {
    await pump(tester, {
      'user': _userJson(),
      'stats': [
        {'mime': 'all', 'size': 1, 'count': 1},
      ],
      'total_size': 4096,
      'total_files': 4,
      'unused': {'mime': 'image/png'},
    });

    expect(
      find.textContaining('STORAGE (${fmt.formatBytes(4096)}'),
      findsOneWidget,
    );
    expect(find.text(fmt.formatBytes(4096)), findsOneWidget);
    expect(find.text('4 files'), findsOneWidget);
    expect(find.text(fmt.formatBytes(1)), findsNothing);
    expect(find.text('No files'), findsNothing);
    expectNoMimeText();
  });

  testWidgets('zero files keeps the empty state', (tester) async {
    await pump(tester, {
      'user': _userJson(),
      'stats': <Object?>[],
      'total_size': 0,
      'total_files': 0,
    });

    expect(
      find.textContaining('STORAGE (${fmt.formatBytes(0)}'),
      findsOneWidget,
    );
    expect(find.text('No files'), findsOneWidget);
    expect(find.text('This user has not uploaded any files'), findsOneWidget);
    expect(find.text('Total size'), findsNothing);
    expectNoMimeText();
  });

  testWidgets('missing stats with explicit totals does not show a type', (
    tester,
  ) async {
    await pump(tester, {
      'user': _userJson(),
      'total_size': 2048,
      'total_files': 2,
    });

    expect(find.text(fmt.formatBytes(2048)), findsOneWidget);
    expect(find.text('2 files'), findsOneWidget);
    expect(find.text('No files'), findsNothing);
    expectNoMimeText();
  });
}
