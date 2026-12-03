import '../migration.dart';

/// Opt-in to keep every MCP tool available while the app UI is PIN-locked.
class AddMcpSettingsFullAccessWhileLocked extends Migration {
  const AddMcpSettingsFullAccessWhileLocked();

  @override
  int get version => 23;

  @override
  String get name => 'add_mcp_settings_full_access_while_locked';

  @override
  Future<void> up(MigrationContext db) => db.addColumn(
    'mcp_settings',
    'full_access_while_locked',
    'INTEGER NOT NULL DEFAULT 0 '
        'CHECK (full_access_while_locked IN (0, 1))',
  );
}
