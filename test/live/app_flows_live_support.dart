// Helpers for `app_flows_live_test.dart`. Opt-in live test support, not a test.

import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart'
    show Uint64List;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:hoodik_app/core/api/api_client.dart';
import 'package:hoodik_app/core/auth/secure_pin_storage.dart';
import 'package:hoodik_app/core/crypto/crypto_service.dart';
import 'package:hoodik_app/core/services/binary_upload_transport.dart';
import 'package:hoodik_app/core/services/chunk_download_transport.dart';
import 'package:hoodik_app/core/services/direct_chunk_upload.dart';
import 'package:hoodik_app/core/services/file_operations.dart';
import 'package:hoodik_app/core/services/offline_manager.dart';
import 'package:hoodik_app/src/rust/api.dart' as rust;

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
const liveServerUrl = String.fromEnvironment(
  'HOODIK_LIVE_URL',
  defaultValue: 'http://localhost:5443',
);

/// Explicit opt-in. Without it the test skips before it ever reaches the
/// network, so no accidental run can register an account or write to a
/// bucket. Compared as a string: `bool.fromEnvironment` only parses the
/// literal `true`, which made `HOODIK_LIVE=1` skip silently.
const liveOptedIn = String.fromEnvironment('HOODIK_LIVE') == '1';

const livePassword = 'correct-horse-battery-staple-9';

final liveApiCalls = <({String method, String path})>[];

class LiveFakePinStorage extends SecurePinStorage {
  LiveFakePinStorage() : super.forTesting(const FlutterSecureStorage());

  @override
  Future<String?> read(String accountId) async => null;

  @override
  Future<bool> has(String accountId) async => false;
}

/// Presigned PUT of staged ciphertext. Same wire shape as
/// [directChunkUploadTask]: PUT, empty header map, the file on disk.
class LiveDirectUpload extends DirectChunkUploadService {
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
      final body = await File(
        p.join(stagingDir, liveChunkName(i)),
      ).readAsBytes();
      final status = await liveSend('PUT', Uri.parse(url), body: body);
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
class LiveTarUpload implements UploadTarTransport {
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
      final resp = await liveExchange(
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
      return liveTarResult(utf8.decode(resp.body));
    } finally {
      final file = File(tarPath);
      if (file.existsSync()) file.deleteSync();
    }
  }
}

/// Download transport. Direct and tar copies are `HttpClient`. Per-chunk is
/// [rust.downloadEncryptedChunks], the same call the production transport
/// makes for that leg.
class LiveChunkTransport implements ChunkDownloadTransport {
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
      final resp = await liveExchange('GET', Uri.parse(urls[i]));
      if (resp.status < 200 || resp.status >= 300) {
        throw Exception(
          'bucket refused presigned GET status code: ${resp.status}',
        );
      }
      await File(p.join(outputDir, liveChunkName(i))).writeAsBytes(resp.body);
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
    final resp = await liveExchange(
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
Future<({bool direct, bool tar})?> liveServerLegs() async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 2);
  try {
    final req = await client.getUrl(
      Uri.parse('$liveServerUrl/api/capabilities'),
    );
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

Future<ApiClient> liveObservingClient({
  required String baseUrl,
  String? accountId,
}) async {
  final client = await ApiClient.create(baseUrl: baseUrl, accountId: accountId);
  client.dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        liveApiCalls.add((method: options.method, path: options.uri.path));
        handler.next(options);
      },
    ),
  );
  return client;
}

Future<void> liveExpectRoundTrip({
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
String liveContainerBody(String pem) {
  return pem
      .split(RegExp(r'\r?\n'))
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty && !line.startsWith('-----'))
      .join();
}

String liveChunkName(int index) => '${index.toString().padLeft(6, '0')}.enc';

UploadTarResult liveTarResult(String body) {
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

Future<int> liveSend(
  String method,
  Uri uri, {
  List<int>? body,
  Map<String, String> headers = const {},
}) async {
  final resp = await liveExchange(method, uri, body: body, headers: headers);
  return resp.status;
}

Future<({int status, List<int> body})> liveExchange(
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
