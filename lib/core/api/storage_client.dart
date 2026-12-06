import 'package:dio/dio.dart';

import 'file_item.dart';

/// Account-level usage figures from `POST /api/storage/stats`.
///
/// [totalSize] and [totalFiles] are set only when the server sends
/// `total_size` / `total_files` as numbers. Older servers omit them, and
/// they stay null. Per-mime rows are not read.
class StorageUsage {
  /// Bytes stored by files the caller owns, counted against [quota].
  final int usedSpace;

  /// Byte limit for the account; null means unlimited.
  final int? quota;

  /// Explicit total bytes from a newer server. Null when the key is absent
  /// or not a number.
  final int? totalSize;

  /// Explicit file count from a newer server. Null when the key is absent
  /// or not a number.
  final int? totalFiles;

  const StorageUsage({
    required this.usedSpace,
    this.quota,
    this.totalSize,
    this.totalFiles,
  });

  factory StorageUsage.fromJson(Map<String, dynamic> json) {
    return StorageUsage(
      usedSpace: json['used_space'] as int? ?? 0,
      quota: json['quota'] as int?,
      totalSize: _optionalJsonInt(json, 'total_size'),
      totalFiles: _optionalJsonInt(json, 'total_files'),
    );
  }
}

/// `null` when [key] is absent, null, or not a number.
int? _optionalJsonInt(Map<String, dynamic> json, String key) {
  if (!json.containsKey(key)) return null;
  final value = json[key];
  if (value is int) return value;
  if (value is num) return value.toInt();
  return null;
}

/// HTTP client scoped to storage-quota and editable-content routes —
/// everything under `/api/storage/*` that is NOT per-file CRUD (see
/// [FilesClient]), search (see [SearchClient]), or version history (see
/// [VersionsClient]).
///
/// Shares the [Dio] instance owned by [ApiClient].
class StorageClient {
  final Dio _dio;

  StorageClient(this._dio);

  /// `GET /api/storage/reindex` — files that still need re-indexing against
  /// the keyed search scheme.
  ///
  /// Membership is derived, not tracked: a file is pending exactly while its
  /// `name_hash` is not yet a keyed tag, so the keyed hash every re-index
  /// writes removes it from this list and an interrupted sweep resumes just
  /// by asking again.
  Future<List<FileItem>> pendingReindex() async {
    final resp = await _dio.get('/api/storage/reindex');
    final rows = resp.data is List ? resp.data as List : const [];

    return rows
        .whereType<Map<String, dynamic>>()
        .map(FileItem.fromJson)
        .toList();
  }

  /// `PUT /api/storage/{id}/reindex` — replace one file's search tags, its
  /// re-keyed `name_hash`, and the content digests re-keyed under the file's
  /// search key.
  ///
  /// [fingerprint] is the account key the tags were derived under. The server
  /// compares it to the live row and refuses a mismatch, so a sweep that
  /// started before a key rotation cannot mark files done under the old key.
  Future<void> reindexFile({
    required String fileId,
    required String nameHash,
    required String fingerprint,
    required List<String> searchTokensRoot,
    required List<String> searchTokensFile,
    List<String>? contentTokensRoot,
    List<String>? contentTokensFile,
    String? md5,
    String? sha1,
    String? sha256,
    String? blake2b,
    List<String>? digestTokensRoot,
    List<String>? digestTokensFile,
  }) async {
    final data = <String, dynamic>{
      'name_hash': nameHash,
      'fingerprint': fingerprint,
      'search_tokens_root': searchTokensRoot,
      'search_tokens_file': searchTokensFile,
    };
    if (contentTokensRoot != null) {
      data['content_tokens_root'] = contentTokensRoot;
    }
    if (contentTokensFile != null) {
      data['content_tokens_file'] = contentTokensFile;
    }
    if (md5 != null) data['md5'] = md5;
    if (sha1 != null) data['sha1'] = sha1;
    if (sha256 != null) data['sha256'] = sha256;
    if (blake2b != null) data['blake2b'] = blake2b;
    if (digestTokensRoot != null) data['digest_tokens_root'] = digestTokensRoot;
    if (digestTokensFile != null) data['digest_tokens_file'] = digestTokensFile;
    await _dio.put('/api/storage/$fileId/reindex', data: data);
  }

  /// `POST /api/storage/stats` for the current account.
  ///
  /// The map has `used_space` and `quota`, plus `total_size` and
  /// `total_files` when the server sent those keys. Per-mime rows are
  /// dropped, whether they are the legacy `stats` array or a single
  /// aggregate `{mime: "all"}` row.
  Future<Map<String, dynamic>> getStats() async {
    final resp = await _dio.post('/api/storage/stats');
    final data = resp.data;
    if (data is! Map) {
      return {'used_space': null, 'quota': null};
    }
    final out = <String, dynamic>{
      'used_space': data['used_space'],
      'quota': data['quota'],
    };
    if (data.containsKey('total_size')) {
      out['total_size'] = data['total_size'];
    }
    if (data.containsKey('total_files')) {
      out['total_files'] = data['total_files'];
    }
    return out;
  }

  /// `PUT /api/storage/{fileId}/content` — allocate a pending version on
  /// the server and stage the in-flight upload. **Does not touch chunks
  /// on disk** — readers continue to see the previous content until the
  /// chunk re-upload finishes.
  ///
  /// Throws [DioException] with `response.statusCode == 409` when another
  /// edit is already in flight; pass `force: true` to abandon it and take
  /// over.
  Future<Map<String, dynamic>> replaceContent({
    required String fileId,
    required int size,
    required int chunks,
    String? encryptedName,
    String? encryptedThumbnail,
    List<String>? searchTokensRoot,
    List<String>? searchTokensFile,
    bool force = false,
  }) async {
    final data = <String, dynamic>{'size': size, 'chunks': chunks};
    if (encryptedName != null) data['encrypted_name'] = encryptedName;
    if (encryptedThumbnail != null) {
      data['encrypted_thumbnail'] = encryptedThumbnail;
    }
    if (searchTokensRoot != null) {
      data['search_tokens_root'] = searchTokensRoot;
    }
    if (searchTokensFile != null) {
      data['search_tokens_file'] = searchTokensFile;
    }
    if (force) data['force'] = true;

    final resp = await _dio.put('/api/storage/$fileId/content', data: data);
    return resp.data;
  }

  /// `PUT /api/storage/{fileId}/editable` — toggle the editable flag on
  /// an existing file. Used to convert a regular `.md` upload into an
  /// editable note (or revert it).
  Future<Map<String, dynamic>> setEditable({
    required String fileId,
    required bool editable,
  }) async {
    final resp = await _dio.put(
      '/api/storage/$fileId/editable',
      data: {'editable': editable},
    );
    return resp.data;
  }
}
