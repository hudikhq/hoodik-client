@Tags(['live'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart'
    show Uint64List;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hoodik_app/core/api/api_client.dart';
import 'package:hoodik_app/core/api/shares_models.dart';
import 'package:hoodik_app/core/auth/auth_service.dart';
import 'package:hoodik_app/core/auth/opaque_account_memory.dart';
import 'package:hoodik_app/core/auth/secure_pin_storage.dart';
import 'package:hoodik_app/core/crypto/crypto_service.dart';
import 'package:hoodik_app/core/crypto/file_crypto.dart';
import 'package:hoodik_app/core/crypto/share_crypto.dart';
import 'package:hoodik_app/core/services/binary_upload_transport.dart';
import 'package:hoodik_app/core/services/chunk_download_transport.dart';
import 'package:hoodik_app/core/services/direct_chunk_upload.dart';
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
import 'package:hoodik_app/src/rust/api.dart' as rust;
import 'package:hoodik_app/src/rust/frb_generated.dart';

/// End to end against a real server: OPAQUE sign-in, own-key wrap, and the
/// production upload and download pipeline.
///
/// Two things keep it out of an ordinary run: `test/live/` is outside the
/// paths `scripts/release-check/unit.sh` collects, and the body below refuses
/// to touch the network unless `HOODIK_LIVE=1` is defined. Run it against a
/// local server (default `http://localhost:5443`), direct-transfer or relay:
///
///     flutter test --dart-define=HOODIK_LIVE=1 --tags live \
///       test/live/app_flows_live_test.dart
///
/// `flutter test` has no host for the OS transfer plugin
/// (`background_downloader`). The pipeline that chooses the leg is the
/// production one. The byte copy that would have been an OS task is an
/// `HttpClient` call with the same shape: a presigned PUT or GET carries no
/// session header, and a tar post carries the transfer token. Per-chunk
/// relay uses the pipeline's main-thread upload loop and the Rust download
/// the app already uses for that leg.
const _serverUrl = String.fromEnvironment(
  'HOODIK_LIVE_URL',
  defaultValue: 'http://localhost:5443',
);

/// Explicit opt-in. Without it the test skips before it ever reaches the
/// network, so no accidental run can register an account or write to a
/// bucket. Compared as a string: `bool.fromEnvironment` only parses the
/// literal `true`, which made `HOODIK_LIVE=1` skip silently.
const _optedIn = String.fromEnvironment('HOODIK_LIVE') == '1';

const _password = 'correct-horse-battery-staple-9';

final _apiCalls = <({String method, String path})>[];

class _FakePinStorage extends SecurePinStorage {
  _FakePinStorage() : super.forTesting(const FlutterSecureStorage());

  @override
  Future<String?> read(String accountId) async => null;

  @override
  Future<bool> has(String accountId) async => false;
}

/// Presigned PUT of staged ciphertext. Same wire shape as
/// [directChunkUploadTask]: PUT, empty header map, the file on disk.
class _LiveDirectUpload extends DirectChunkUploadService {
  int completed = 0;

  @override
  Future<void> upload({
    required String accountId,
    required String fileId,
    required List<String> urls,
    required String stagingDir,
    required int fileSize,
    void Function(int completedChunks, int transferredBytes)? onProgress,
  }) async {
    var done = 0;
    for (var i = 0; i < urls.length; i++) {
      final url = urls[i];
      if (url.isEmpty) {
        done += 1;
        continue;
      }
      final body = await File(p.join(stagingDir, _chunkName(i))).readAsBytes();
      final status = await _send('PUT', Uri.parse(url), body: body);
      if (status < 200 || status >= 300) {
        throw Exception('bucket refused presigned PUT status code: $status');
      }
      done += 1;
      onProgress?.call(done, fileSize);
    }
    completed += 1;
  }
}

/// Tar upload through the real packer and a plain POST. The production
/// transport hands the same archive to the OS plugin.
class _LiveTarUpload implements UploadTarTransport {
  int completed = 0;

  @override
  Future<UploadTarResult> uploadAsTar({
    required String baseUrl,
    required String transferToken,
    required String fileId,
    required String chunksDir,
    required int chunkCount,
    void Function(int transferred, int total)? onProgress,
  }) async {
    final tarPath = p.join(
      Directory.systemTemp.path,
      'hoodik-live-upload-$fileId.tar',
    );
    await Directory(p.dirname(tarPath)).create(recursive: true);
    try {
      rust.packChunksToTar(
        chunksDir: chunksDir,
        chunkCount: BigInt.from(chunkCount),
        tarPath: tarPath,
      );
      final bytes = await File(tarPath).readAsBytes();
      final url = '$baseUrl/api/storage/$fileId?format=tar';
      final resp = await _exchange(
        'POST',
        Uri.parse(url),
        body: bytes,
        headers: {
          'Authorization': 'Bearer $transferToken',
          'Content-Type': 'application/x-tar',
        },
      );
      if (resp.status < 200 || resp.status >= 300) {
        throw Exception('POST $url status code: ${resp.status}');
      }
      onProgress?.call(bytes.length, bytes.length);
      completed += 1;
      return _tarResult(utf8.decode(resp.body));
    } finally {
      final file = File(tarPath);
      if (file.existsSync()) file.deleteSync();
    }
  }
}

/// Download transport. Direct and tar copies are `HttpClient`. Per-chunk is
/// [rust.downloadEncryptedChunks], the same call the production transport
/// makes for that leg.
class _LiveChunkTransport implements ChunkDownloadTransport {
  @override
  Future<void> downloadDirectChunks({
    required String fileId,
    required List<String> urls,
    required int fileSize,
    required String outputDir,
    required List<int> alreadyDownloaded,
    required String accountId,
    void Function(int completedChunks, int transferredBytes)? onProgress,
  }) async {
    await Directory(outputDir).create(recursive: true);
    final skip = alreadyDownloaded.toSet();
    var done = skip.length;
    for (var i = 0; i < urls.length; i++) {
      if (skip.contains(i) || urls[i].isEmpty) continue;
      final resp = await _exchange('GET', Uri.parse(urls[i]));
      if (resp.status < 200 || resp.status >= 300) {
        throw Exception(
          'bucket refused presigned GET status code: ${resp.status}',
        );
      }
      await File(p.join(outputDir, _chunkName(i))).writeAsBytes(resp.body);
      done += 1;
      onProgress?.call(done, fileSize);
    }
  }

  @override
  Future<void> downloadAsTar({
    required String baseUrl,
    required String cookie,
    required String fileId,
    required int fileSize,
    required int chunkCount,
    required String outputDir,
    required List<int> alreadyDownloaded,
    required String accountId,
    void Function(int completedChunks, int transferredBytes)? onProgress,
  }) async {
    final url = '$baseUrl/api/storage/$fileId?format=tar';
    final resp = await _exchange(
      'GET',
      Uri.parse(url),
      headers: cookie.isEmpty ? const {} : {'Cookie': cookie},
    );
    if (resp.status < 200 || resp.status >= 300) {
      throw Exception('GET $url status code: ${resp.status}');
    }
    final tarPath = p.join(
      Directory.systemTemp.path,
      'hoodik-live-download-$fileId.tar',
    );
    try {
      await File(tarPath).writeAsBytes(resp.body);
      await Directory(outputDir).create(recursive: true);
      rust.unpackTarToChunks(tarPath: tarPath, outputDir: outputDir);
      onProgress?.call(chunkCount, fileSize);
    } finally {
      final file = File(tarPath);
      if (file.existsSync()) file.deleteSync();
    }
  }

  @override
  Future<void> downloadPerChunk({
    required String baseUrl,
    required String cookie,
    required String fileId,
    required int fileSize,
    required int chunkCount,
    required String outputDir,
    required List<int> alreadyDownloaded,
    required String accountId,
    void Function(int completedChunks, int transferredBytes)? onProgress,
  }) {
    return rust.downloadEncryptedChunks(
      baseUrl: baseUrl,
      cookie: cookie,
      fileId: fileId,
      fileSize: BigInt.from(fileSize),
      chunkCount: BigInt.from(chunkCount),
      outputDir: outputDir,
      alreadyDownloaded: Uint64List.fromList(alreadyDownloaded),
      directUrls: const [],
    );
  }
}

/// Which legs the server under test offers, or null when nothing answers.
Future<({bool direct, bool tar})?> _serverLegs() async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 2);
  try {
    final req = await client.getUrl(Uri.parse('$_serverUrl/api/capabilities'));
    final resp = await req.close();
    final body = jsonDecode(await resp.transform(utf8.decoder).join()) as Map;
    return (
      direct: body['direct_transfer'] == true,
      tar: body['tar_transfer'] != false,
    );
  } catch (_) {
    return null;
  } finally {
    client.close(force: true);
  }
}

Future<ApiClient> _observingClient({
  required String baseUrl,
  String? accountId,
}) async {
  final client = await ApiClient.create(baseUrl: baseUrl, accountId: accountId);
  client.dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        _apiCalls.add((method: options.method, path: options.uri.path));
        handler.next(options);
      },
    ),
  );
  return client;
}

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
    _apiCalls.clear();
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await db.insertServer(
      const ServersCompanion(
        id: Value('live'),
        url: Value(_serverUrl),
        name: Value('live'),
      ),
    );
    opaque = OpaqueAccountMemory();
    auth = AuthService(
      db,
      _FakePinStorage(),
      opaqueAccounts: opaque,
      clientFactory: _observingClient,
    );
  });

  tearDown(() async => db.close());

  test(
    'OPAQUE sign-in wraps a file and a note to the account key',
    () async {
      if (!_optedIn) {
        markTestSkipped('set --dart-define=HOODIK_LIVE=1 to run the live test');
        return;
      }
      final legs = await _serverLegs();
      if (legs == null) {
        markTestSkipped('no server at $_serverUrl');
        return;
      }

      WorkerManager? workers;
      String? binId;
      String? noteId;
      try {
        final server = (await db.getAllServers()).single;
        final email =
            'flows-${DateTime.now().microsecondsSinceEpoch}@example.com';
        await auth.register(server: server, email: email, password: _password);
        await auth.logout();

        final account = await auth.login(
          server: server,
          email: email,
          password: _password,
        );
        expect(auth.isLoggedIn, isTrue);
        expect(await opaque.contains(account.id), isTrue);
        expect(
          _apiCalls.where(
            (call) => call.method == 'POST' && call.path == '/api/auth/login',
          ),
          isEmpty,
          reason: 'password login must not run for an OPAQUE account',
        );
        expect(
          _apiCalls.any(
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
          _containerBody(ownKey!),
          _containerBody(row!.wrappingPublicKey!),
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

        final direct = _LiveDirectUpload();
        final tar = _LiveTarUpload();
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
          chunkDownloadTransport: _LiveChunkTransport(),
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

        await _expectRoundTrip(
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
        await _expectRoundTrip(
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
          _apiCalls.where(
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

Future<void> _expectRoundTrip({
  required FileOperations ops,
  required ApiClient client,
  required CryptoService crypto,
  required String wrappingPrivate,
  required OfflineManager offline,
  required String accountId,
  required String fileId,
  required Uint8List expected,
}) async {
  final meta = FileItem.fromJson(await client.files.getFileMetadata(fileId));
  expect(meta.finishedUploadAt, isNotNull);
  expect(meta.encryptedKey, isNotNull);
  final fileKey = crypto.wrappingUnwrap(
    blob: meta.encryptedKey!,
    privatePem: wrappingPrivate,
  );
  expect(fileKey, isNotEmpty);
  // The upload promotes its ciphertext into the offline cache. Drop that
  // copy so the download below actually fetches.
  await offline.removeCachedFile(accountId, fileId);
  final got = await ops.downloadFile(
    meta,
    fileKey: fileKey,
    showInTransfers: false,
  );
  expect(got, equals(expected));
}

/// SHA-free stand-in for the container compare [OwnWrappingKey] uses:
/// armor and line breaks are not part of the key.
String _containerBody(String pem) {
  return pem
      .split(RegExp(r'\r?\n'))
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty && !line.startsWith('-----'))
      .join();
}

String _chunkName(int index) => '${index.toString().padLeft(6, '0')}.enc';

UploadTarResult _tarResult(String body) {
  if (body.isEmpty) {
    return const UploadTarResult(chunksStored: 0, finishedUploadAt: null);
  }
  final decoded = jsonDecode(body);
  if (decoded is! Map) {
    throw FormatException('tar upload response was not a JSON object');
  }
  return UploadTarResult(
    chunksStored: (decoded['chunks_stored'] as num?)?.toInt() ?? 0,
    finishedUploadAt: (decoded['finished_upload_at'] as num?)?.toInt(),
  );
}

Future<int> _send(
  String method,
  Uri uri, {
  List<int>? body,
  Map<String, String> headers = const {},
}) async {
  final resp = await _exchange(method, uri, body: body, headers: headers);
  return resp.status;
}

Future<({int status, List<int> body})> _exchange(
  String method,
  Uri uri, {
  List<int>? body,
  Map<String, String> headers = const {},
}) async {
  final client = HttpClient();
  try {
    final req = await client.openUrl(method, uri);
    headers.forEach(req.headers.set);
    if (body != null) {
      req.contentLength = body.length;
      req.add(body);
    }
    final resp = await req.close();
    final bytes = await resp.fold<List<int>>(
      <int>[],
      (acc, chunk) => acc..addAll(chunk),
    );
    return (status: resp.statusCode, body: bytes);
  } finally {
    client.close(force: true);
  }
}
