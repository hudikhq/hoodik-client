import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoodik_app/core/storage/database.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() async => db.close());

  test('full access while locked defaults to off', () async {
    await db.upsertMcpSettings(
      'acct',
      const McpSettingsCompanion(enabled: Value(true)),
    );
    final row = await db.getMcpSettings('acct');
    expect(row!.fullAccessWhileLocked, isFalse);
    expect(row.allowReadOnlyWhileLocked, isFalse);
  });

  test('insert path keeps full access while locked', () async {
    await db.upsertMcpSettings(
      'acct',
      const McpSettingsCompanion(fullAccessWhileLocked: Value(true)),
    );
    expect((await db.getMcpSettings('acct'))!.fullAccessWhileLocked, isTrue);
  });

  test('update path flips full access while locked', () async {
    await db.upsertMcpSettings(
      'acct',
      const McpSettingsCompanion(enabled: Value(true)),
    );
    await db.upsertMcpSettings(
      'acct',
      const McpSettingsCompanion(
        allowReadOnlyWhileLocked: Value(false),
        fullAccessWhileLocked: Value(true),
      ),
    );
    final row = await db.getMcpSettings('acct');
    expect(row!.fullAccessWhileLocked, isTrue);
    expect(row.enabled, isTrue);
  });
}
