import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoodik_app/core/mcp/mcp_audit_logger.dart';
import 'package:hoodik_app/core/mcp/mcp_auditing_dispatcher.dart';
import 'package:hoodik_app/core/mcp/mcp_lock_gating_dispatcher.dart';
import 'package:hoodik_app/core/mcp/mcp_locked_access.dart';
import 'package:hoodik_app/core/mcp/mcp_protocol.dart';
import 'package:hoodik_app/core/mcp/mcp_tool_handler.dart';
import 'package:hoodik_app/core/storage/database.dart';
import 'package:hoodik_app/core/storage/mcp_audit_dao.dart';

import 'helpers/fake_mcp_gateway.dart';

Future<Map<String, dynamic>> _call(
  McpToolDispatcher handler,
  String tool, {
  Map<String, dynamic> args = const {},
  int id = 1,
}) {
  return handler.handleToolCall(
    McpRequest(
      jsonrpc: '2.0',
      method: 'tools/call',
      id: id,
      params: {'name': tool, 'arguments': args},
    ),
  );
}

bool _isLockedError(Map<String, dynamic> response) {
  return response['error']?['code'] == mcpErrorUserLocked;
}

void main() {
  late AppDatabase db;
  late FakeMcpGateway gateway;
  late McpToolDispatcher auditing;
  late McpAuditLogger auditLogger;

  bool locked = false;
  bool allowReadOnly = false;
  bool fullAccess = false;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    gateway = FakeMcpGateway();
    auditLogger = McpAuditLogger(db);
    locked = false;
    allowReadOnly = false;
    fullAccess = false;

    auditing = AuditingMcpToolDispatcher(
      inner: McpToolHandler(
        gateway,
        isLocked: () => locked,
        lockedAccess: () => McpLockedAccess.fromFlags(
          allowReadOnly: allowReadOnly,
          fullAccess: fullAccess,
        ),
      ),
      logger: auditLogger,
      bearerTokenResolver: () => 'bearer-token',
      accountIdResolver: () => 'acct',
    );
  });

  tearDown(() async => db.close());

  LockGatingMcpToolDispatcher makeDispatcher() => LockGatingMcpToolDispatcher(
    inner: auditing,
    auditLogger: auditLogger,
    isLockedResolver: () => locked,
    allowReadOnlyWhileLockedResolver: () => allowReadOnly,
    fullAccessWhileLockedResolver: () => fullAccess,
    bearerTokenResolver: () => 'bearer-token',
    accountIdResolver: () => 'acct',
  );

  test('read-only tool classification covers list/search/storage tools', () {
    expect(isReadOnlyMcpTool('list_files'), isTrue);
    expect(isReadOnlyMcpTool('resolve_path'), isTrue);
    expect(isReadOnlyMcpTool('list_notes'), isTrue);
    expect(isReadOnlyMcpTool('search_files'), isTrue);
    expect(isReadOnlyMcpTool('storage_stats'), isTrue);
    expect(isReadOnlyMcpTool('health'), isTrue);

    expect(isReadOnlyMcpTool('read_file'), isFalse);
    expect(isReadOnlyMcpTool('read_note'), isFalse);
    expect(isReadOnlyMcpTool('find_in_note'), isFalse);
    expect(isReadOnlyMcpTool('write_file'), isFalse);
    expect(isReadOnlyMcpTool('rename_file'), isFalse);
    expect(isReadOnlyMcpTool('delete_file'), isFalse);
    expect(isReadOnlyMcpTool('move_files'), isFalse);
    expect(isReadOnlyMcpTool('create_directory'), isFalse);
    expect(isReadOnlyMcpTool('create_note'), isFalse);
    expect(isReadOnlyMcpTool('update_note'), isFalse);
  });

  test('unlocked + any tool = call forwarded, no denial audit row', () async {
    locked = false;
    await gateway.createFolder('docs');

    final response = await _call(makeDispatcher(), 'list_files');
    expect(_isLockedError(response), isFalse);

    final entries = await db.getMcpAuditEntries();
    expect(entries.where((e) => e.resultStatus == 'denied'), isEmpty);
  });

  test('locked + crypto tool = denied with locked error code', () async {
    locked = true;

    final response = await _call(
      makeDispatcher(),
      'read_file',
      args: {'file_id': 'irrelevant'},
    );

    expect(response['error']['code'], mcpErrorUserLocked);
    expect(response['error']['message'], contains('user locked'));

    final entries = await db.getMcpAuditEntries();
    expect(entries, hasLength(1));
    expect(entries.single.resultStatus, 'denied');
    expect(entries.single.toolName, 'read_file');
    // The inner gateway must never have been touched.
    expect(gateway.files, isEmpty);
  });

  test('locked + read-only tool + policy off = denied', () async {
    locked = true;
    allowReadOnly = false;

    final response = await _call(makeDispatcher(), 'list_files');
    expect(_isLockedError(response), isTrue);

    final entries = await db.getMcpAuditEntries();
    expect(entries, hasLength(1));
    expect(entries.single.resultStatus, 'denied');
    expect(entries.single.toolName, 'list_files');
  });

  test('locked + read-only tool + policy on = allowed', () async {
    locked = true;
    allowReadOnly = true;

    await gateway.createFolder('docs');

    final response = await _call(makeDispatcher(), 'list_files');
    expect(_isLockedError(response), isFalse);
    // list_files flowing through the audit decorator writes exactly one "ok" row.
    final entries = await db.getMcpAuditEntries();
    expect(entries.where((e) => e.resultStatus == 'ok'), hasLength(1));
    expect(entries.where((e) => e.resultStatus == 'denied'), isEmpty);
  });

  test(
    'health when locked is allowed even if read-only policy is off',
    () async {
      locked = true;
      allowReadOnly = false;

      final response = await _call(makeDispatcher(), 'health');
      expect(_isLockedError(response), isFalse);
      expect(response['error'], isNull);

      final result = response['result'] as Map<String, dynamic>;
      expect(result['isError'], isNot(true));
      final text = (result['content'] as List).first['text'] as String;
      expect(text, contains('"running":true'));
      expect(text, contains('"locked":true'));
      expect(text, contains('"ready":false'));
      expect(text, contains('"access":"none"'));

      final entries = await db.getMcpAuditEntries();
      expect(entries.where((e) => e.resultStatus == 'denied'), isEmpty);
    },
  );

  test('health when unlocked reports ready', () async {
    locked = false;

    final response = await _call(makeDispatcher(), 'health');
    expect(_isLockedError(response), isFalse);
    final result = response['result'] as Map<String, dynamic>;
    final text = (result['content'] as List).first['text'] as String;
    expect(text, contains('"running":true'));
    expect(text, contains('"locked":false'));
    expect(text, contains('"ready":true'));
    expect(text, contains('"access":"full"'));
  });

  test('locked + crypto tool + policy on = still denied', () async {
    locked = true;
    allowReadOnly = true;

    final response = await _call(
      makeDispatcher(),
      'write_file',
      args: {'name': 'x.txt', 'content': 'y'},
    );
    expect(_isLockedError(response), isTrue);
    expect(response['error']['message'], contains('read-only'));

    // Gateway must remain untouched — write_file never reached it.
    expect(gateway.files, isEmpty);
  });

  test('unlocking mid-session lets the next call through', () async {
    locked = true;
    final dispatcher = makeDispatcher();

    final denied = await _call(
      dispatcher,
      'create_directory',
      args: {'name': 'nope'},
    );
    expect(_isLockedError(denied), isTrue);

    locked = false;
    final ok = await _call(
      dispatcher,
      'create_directory',
      args: {'name': 'yes'},
      id: 2,
    );
    expect(_isLockedError(ok), isFalse);

    final entries = await db.getMcpAuditEntries();
    // Denials entry is written by lock gating; the "ok" audit row is written
    // by the auditing decorator below it — two total rows, one denied, one ok.
    expect(entries.where((e) => e.resultStatus == 'denied'), hasLength(1));
    expect(entries.where((e) => e.resultStatus == 'ok'), hasLength(1));
  });

  test(
    'denied audit row stores params hash, not plaintext arguments',
    () async {
      locked = true;

      await _call(
        makeDispatcher(),
        'write_file',
        args: {'name': 'secret-filename.md', 'content': 'secret content'},
      );

      final entry = (await db.getMcpAuditEntries()).single;
      expect(entry.resultStatus, 'denied');
      expect(entry.paramsHash.length, 64);
      // Raw plaintext must never appear in any stored column.
      expect(entry.paramsHash, isNot(contains('secret-filename')));
      expect(entry.errorMessage ?? '', isNot(contains('secret-filename')));
      expect(entry.errorMessage ?? '', isNot(contains('secret content')));
    },
  );

  group('full access while locked', () {
    test('default stays gated: locked + write tool = denied', () async {
      locked = true;

      final response = await _call(
        makeDispatcher(),
        'create_note',
        args: {'name': 'n.md', 'content': 'x'},
      );
      expect(_isLockedError(response), isTrue);
      expect(gateway.files, isEmpty);
    });

    test('locked + full access = write tool served', () async {
      locked = true;
      fullAccess = true;

      final response = await _call(
        makeDispatcher(),
        'write_file',
        args: {'name': 'x.txt', 'content': 'y'},
      );
      expect(_isLockedError(response), isFalse);
      expect(response['error'], isNull);
      expect((response['result'] as Map)['isError'], isNot(true));
      expect(gateway.files, isNotEmpty);

      final entries = await db.getMcpAuditEntries();
      expect(entries.where((e) => e.resultStatus == 'denied'), isEmpty);
      expect(entries.where((e) => e.resultStatus == 'ok'), hasLength(1));
    });

    test(
      'locked + full access = crypto read and mutate tools served',
      () async {
        locked = true;
        fullAccess = true;
        final dispatcher = makeDispatcher();

        for (final tool in [
          'create_directory',
          'list_files',
          'storage_stats',
        ]) {
          final response = await _call(
            dispatcher,
            tool,
            args: tool == 'create_directory' ? {'name': 'd'} : const {},
          );
          expect(_isLockedError(response), isFalse, reason: tool);
        }
        final entries = await db.getMcpAuditEntries();
        expect(entries.where((e) => e.resultStatus == 'denied'), isEmpty);
      },
    );

    test('full access supersedes read-only when both flags are set', () async {
      locked = true;
      allowReadOnly = true;
      fullAccess = true;

      final response = await _call(
        makeDispatcher(),
        'write_file',
        args: {'name': 'x.txt', 'content': 'y'},
      );
      expect(_isLockedError(response), isFalse);
      expect(gateway.files, isNotEmpty);
    });

    test('read-only still denies writes when full access is off', () async {
      locked = true;
      allowReadOnly = true;
      fullAccess = false;
      final dispatcher = makeDispatcher();

      final listed = await _call(dispatcher, 'list_files');
      expect(_isLockedError(listed), isFalse);

      final write = await _call(
        dispatcher,
        'write_file',
        args: {'name': 'x.txt', 'content': 'y'},
        id: 2,
      );
      expect(_isLockedError(write), isTrue);
      expect(write['error']['message'], contains('read-only'));
    });

    test('turning full access off mid-session gates the next call', () async {
      locked = true;
      fullAccess = true;
      final dispatcher = makeDispatcher();

      final ok = await _call(
        dispatcher,
        'create_directory',
        args: {'name': 'a'},
      );
      expect(_isLockedError(ok), isFalse);

      fullAccess = false;
      final denied = await _call(
        dispatcher,
        'create_directory',
        args: {'name': 'b'},
        id: 2,
      );
      expect(_isLockedError(denied), isTrue);
    });

    test('health while locked + full access reports ready', () async {
      locked = true;
      fullAccess = true;

      final response = await _call(makeDispatcher(), 'health');
      final result = response['result'] as Map<String, dynamic>;
      final text = (result['content'] as List).first['text'] as String;
      expect(text, contains('"locked":true'));
      expect(text, contains('"ready":true'));
      expect(text, contains('"access":"full"'));
    });

    test('health while locked + read-only reports not ready', () async {
      locked = true;
      allowReadOnly = true;

      final response = await _call(makeDispatcher(), 'health');
      final result = response['result'] as Map<String, dynamic>;
      final text = (result['content'] as List).first['text'] as String;
      expect(text, contains('"locked":true'));
      expect(text, contains('"ready":false'));
      expect(text, contains('"access":"read_only"'));
    });

    test('dispatcher without the full-access resolver stays gated', () async {
      locked = true;
      fullAccess = true; // ignored: resolver not wired
      final dispatcher = LockGatingMcpToolDispatcher(
        inner: auditing,
        auditLogger: auditLogger,
        isLockedResolver: () => locked,
        allowReadOnlyWhileLockedResolver: () => false,
        bearerTokenResolver: () => 'bearer-token',
        accountIdResolver: () => 'acct',
      );

      final response = await _call(
        dispatcher,
        'write_file',
        args: {'name': 'x.txt', 'content': 'y'},
      );
      expect(_isLockedError(response), isTrue);
    });
  });

  group('McpLockedAccess', () {
    test('fromFlags resolves the three modes, full access wins', () {
      expect(
        McpLockedAccess.fromFlags(allowReadOnly: false, fullAccess: false),
        McpLockedAccess.blocked,
      );
      expect(
        McpLockedAccess.fromFlags(allowReadOnly: true, fullAccess: false),
        McpLockedAccess.readOnly,
      );
      expect(
        McpLockedAccess.fromFlags(allowReadOnly: false, fullAccess: true),
        McpLockedAccess.full,
      );
      expect(
        McpLockedAccess.fromFlags(allowReadOnly: true, fullAccess: true),
        McpLockedAccess.full,
      );
    });

    test('persisted flags round-trip and never both set', () {
      for (final mode in McpLockedAccess.values) {
        expect(mode.allowReadOnlyFlag && mode.fullAccessFlag, isFalse);
        expect(
          McpLockedAccess.fromFlags(
            allowReadOnly: mode.allowReadOnlyFlag,
            fullAccess: mode.fullAccessFlag,
          ),
          mode,
        );
      }
    });

    test('session refresh kept alive only for a running, opted-in server', () {
      expect(
        mcpKeepsSessionAlive(
          serverRunning: true,
          lockedAccess: McpLockedAccess.full,
        ),
        isTrue,
      );
      expect(
        mcpKeepsSessionAlive(
          serverRunning: true,
          lockedAccess: McpLockedAccess.readOnly,
        ),
        isTrue,
      );
      expect(
        mcpKeepsSessionAlive(
          serverRunning: true,
          lockedAccess: McpLockedAccess.blocked,
        ),
        isFalse,
      );
      expect(
        mcpKeepsSessionAlive(
          serverRunning: false,
          lockedAccess: McpLockedAccess.full,
        ),
        isFalse,
      );
    });
  });
}
