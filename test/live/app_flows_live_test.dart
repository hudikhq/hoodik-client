@Tags(['live'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hoodik_app/core/api/shares_models.dart';
import 'package:hoodik_app/core/auth/auth_service.dart';
import 'package:hoodik_app/core/auth/opaque_account_memory.dart';
import 'package:hoodik_app/core/crypto/crypto_service.dart';
import 'package:hoodik_app/core/crypto/file_crypto.dart';
import 'package:hoodik_app/core/crypto/share_crypto.dart';
import 'package:hoodik_app/core/services/file_operations.dart';
import 'package:hoodik_app/core/services/offline_manager.dart';
import 'package:hoodik_app/core/services/shared_folder_target.dart';
import 'package:hoodik_app/core/services/shared_folder_upload.dart';
import 'package:hoodik_app/core/services/tar_fallback.dart';
import 'package:hoodik_app/core/services/transfer_manager.dart';
import 'package:hoodik_app/core/storage/database.dart';
import 'package:hoodik_app/core/utils/l10n_lookup.dart';
import 'package:hoodik_app/core/workers/worker_manager.dart';
import 'package:hoodik_app/features/shares/services/folder_membership.dart';
import 'package:hoodik_app/src/rust/frb_generated.dart';

import 'app_flows_live_support.dart';

void main() {
  late AppDatabase db;
  late OpaqueAccountMemory opaque;
  late AuthService auth;
  late Directory support;

  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    // flutter_test installs an HttpOverrides that answers every request with an
    // empty 400 so unit tests cannot reach the network. This suite exists to
    // reach it.
    HttpOverrides.global = null;

    await RustLib.init();
    support = Directory.systemTemp.createTempSync('hoodik-live-flows');

    // The real client keeps its cookie jar under the app support directory,
    // which is a platform channel this harness has no host for.
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => support.path,
    );
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider_macos'),
      (call) async => support.path,
    );
  });

  tearDownAll(() {
    if (support.existsSync()) support.deleteSync(recursive: true);
  });

  setUp(() async {
    liveApiCalls.clear();
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await db.insertServer(
      const ServersCompanion(
        id: Value('live'),
        url: Value(liveServerUrl),
        name: Value('live'),
      ),
    );
    opaque = OpaqueAccountMemory();
    auth = AuthService(
      db,
      LiveFakePinStorage(),
      opaqueAccounts: opaque,
      clientFactory: liveObservingClient,
    );
  });

  tearDown(() async => db.close());

  test(
    'OPAQUE sign-in wraps a file and a note to the account key',
    () async {
      if (!liveOptedIn) {
        markTestSkipped('set --dart-define=HOODIK_LIVE=1 to run the live test');
        return;
      }
      final legs = await liveServerLegs();
      if (legs == null) {
        markTestSkipped('no server at $liveServerUrl');
        return;
      }

      WorkerManager? workers;
      String? binId;
      String? noteId;
      try {
        final server = (await db.getAllServers()).single;
        final email =
            'flows-${DateTime.now().microsecondsSinceEpoch}@example.com';
        await auth.register(
          server: server,
          email: email,
          password: livePassword,
        );
        await auth.logout();

        final account = await auth.login(
          server: server,
          email: email,
          password: livePassword,
        );
        expect(auth.isLoggedIn, isTrue);
        expect(await opaque.contains(account.id), isTrue);
        expect(
          liveApiCalls.where(
            (call) => call.method == 'POST' && call.path == '/api/auth/login',
          ),
          isEmpty,
          reason: 'password login must not run for an OPAQUE account',
        );
        expect(
          liveApiCalls.any(
            (call) =>
                call.method == 'POST' && call.path == '/api/auth/login/finish',
          ),
          isTrue,
          reason: 'OPAQUE login did not finish',
        );

        final row = await db.getAccountById(account.id);
        final ownKey = await auth.ownWrappingPublicKey();
        expect(ownKey, isNotNull);
        expect(row?.wrappingPublicKey, isNotNull);
        expect(
          liveContainerBody(ownKey!),
          liveContainerBody(row!.wrappingPublicKey!),
        );

        final client = auth.activeClient!;
        final pk = auth.decryptedPrivateKey!;
        final wrapPriv = auth.decryptedWrappingPrivateKey;
        if (wrapPriv == null) {
          fail('no wrapping private key after login');
        }
        const crypto = CryptoService();

        Capabilities caps;
        try {
          caps = await client.shares.getCapabilities();
        } catch (_) {
          caps = const Capabilities.disabled();
        }
        // ignore: avoid_print
        print(
          'server capabilities direct_transfer=${caps.directTransfer} '
          'tar_transfer=${caps.tarTransfer}',
        );

        final direct = LiveDirectUpload();
        final tar = LiveTarUpload();
        final transferManager = TransferManager();
        workers = WorkerManager(
          transferManager: transferManager,
          apiClient: client,
        );
        await workers.init(baseUrl: client.baseUrl);
        if (!workers.encryptWorkerActive) {
          throw StateError('encrypt worker failed to start');
        }

        final offline = OfflineManager(db);
        final tarCache = TarCapabilityCache();
        if (!caps.tarTransfer) tarCache.markUnsupported(client.baseUrl);

        final shareCrypto = ShareCrypto(
          privateKeyPem: pk,
          wrappingPrivateKeyPem: wrapPriv,
          crypto: crypto,
        );
        final userId = account.userId;
        final sharedUpload = userId.isEmpty
            ? null
            : SharedFolderUpload(
                client: client.shares,
                folderMembership: FolderMembership(
                  crypto: shareCrypto,
                  db: db,
                  ownerUserId: userId,
                ),
                shareCrypto: shareCrypto,
                callerUserId: userId,
                ownWrapPublicKey: auth.ownWrappingPublicKey,
              );

        final ops = FileOperations(
          client: client,
          privateKeyPem: pk,
          publicKeyPem: account.publicKey!,
          wrappingPrivateKeyPem: wrapPriv,
          crypto: crypto,
          resolveOwnWrapPublicKey: () =>
              auth.ownWrappingPublicKey().then((key) {
                if (key == null || key.isEmpty) {
                  throw Exception(ambientL10n.filesPublicKeyUnavailable);
                }
                return key;
              }),
          defaultCipher: caps.defaultCipher,
          transferManager: transferManager,
          workerManager: workers,
          offlineManager: offline,
          // The OS uploader cannot enqueue tasks in this harness. Null selects
          // the pipeline's main-thread chunk loop, which is the production
          // path when that service is absent.
          backgroundUploadService: null,
          directUpload: caps.directTransfer ? direct : null,
          directTransfer: caps.directTransfer,
          tarCapabilityCache: tarCache,
          tarSupported: caps.tarTransfer,
          chunkDownloadTransport: LiveChunkTransport(),
          uploadTarTransport: tar,
          database: db,
          accountId: account.id,
          sharedTarget: SharedFolderTargetResolver(
            files: client.files,
            sharingEnabled: caps.sharingEnabled,
          ),
          sharedUpload: sharedUpload,
        );

        final plaintext = Uint8List.fromList(
          List.generate(4096, (i) => (i * 7 + 13) % 251),
        );
        final binName = 'flows-${DateTime.now().microsecondsSinceEpoch}.bin';
        final binFile = File(p.join(support.path, binName));
        await binFile.writeAsBytes(plaintext, flush: true);
        await ops.uploadFile(binFile.path);

        final uploadLeg = direct.completed > 0
            ? 'direct'
            : tar.completed > 0
            ? 'relay-tar'
            : 'relay-chunks';
        // ignore: avoid_print
        print('direct_transfer=${caps.directTransfer} upload_leg=$uploadLeg');
        if (caps.directTransfer) {
          expect(
            uploadLeg,
            'direct',
            reason: 'a direct-transfer server must take the presigned path',
          );
        }

        final nameHash = FileCrypto(
          privateKeyPem: pk,
          wrappingPrivateKeyPem: wrapPriv,
          crypto: crypto,
        ).hashFileName(binName);
        final listed = await client.files.checkNameHash(nameHash);
        expect(listed, isNotNull, reason: 'uploaded file was not listed');
        final uploadedId = listed!['id'] as String;
        binId = uploadedId;

        await liveExpectRoundTrip(
          ops: ops,
          client: client,
          crypto: crypto,
          wrappingPrivate: wrapPriv,
          offline: offline,
          accountId: account.id,
          fileId: uploadedId,
          expected: plaintext,
        );

        const first = 'note body, first write';
        const second = 'note body, second write';
        const third = 'note body, third write';
        final createdNote = await ops.createNote('live-note.md', first);
        noteId = createdNote;
        await ops.updateNoteContent(createdNote, second);
        await ops.updateNoteContent(createdNote, third);
        await liveExpectRoundTrip(
          ops: ops,
          client: client,
          crypto: crypto,
          wrappingPrivate: wrapPriv,
          offline: offline,
          accountId: account.id,
          fileId: createdNote,
          expected: Uint8List.fromList(utf8.encode(third)),
        );

        expect(
          liveApiCalls.where(
            (call) => call.method == 'POST' && call.path == '/api/auth/login',
          ),
          isEmpty,
        );
      } on DioException catch (e) {
        fail(
          '${e.requestOptions.method} ${e.requestOptions.path} '
          '-> ${e.response?.statusCode}: ${e.response?.data}',
        );
      } finally {
        final client = auth.activeClient;
        if (client != null) {
          for (final id in [binId, noteId]) {
            if (id == null) continue;
            try {
              await client.files.deleteFile(id);
            } catch (_) {}
          }
        }
        workers?.dispose();
        try {
          await auth.logout();
        } catch (_) {}
      }
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );
}
