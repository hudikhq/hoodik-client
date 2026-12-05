import 'dart:typed_data';

import '../../../core/api/api_client.dart';
import '../../../core/crypto/file_crypto.dart';
import '../../../core/services/thumbnail_loader.dart';
import '../../../core/utils/log_redact.dart';
import '../../../core/utils/logger.dart';
import '../screens/link_tile.dart';

const _log = Logger('LinksLoader');

/// A decrypted `/api/links` listing: the display rows plus deferred
/// per-link thumbnail resolutions. Rows render immediately; each
/// thumbnail future completes with `(linkId, bytes)` once its blob is
/// decrypted, or null when the link has none / decryption failed.
class LoadedLinks {
  final List<LinkItem> items;
  final List<Future<(String, Uint8List)?>> thumbnails;

  const LoadedLinks({required this.items, required this.thumbnails});
}

/// Decrypt the raw `/api/links` rows client-side. A row whose cipher this
/// build does not know, or whose key or name fails to decrypt, stays in
/// the list marked [LinkUndecryptable] so the owner can still delete it.
/// Thumbnail loads start immediately but are surfaced as futures so the
/// caller can render the listing first and patch rows in as they complete.
/// Undecryptable rows get no thumbnail.
LoadedLinks decryptLinkListing({
  required List<dynamic> rawLinks,
  required FileCrypto fileCrypto,
  required ApiClient client,
}) {
  final items = <LinkItem>[];
  final thumbnails = <Future<(String, Uint8List)?>>[];

  for (final raw in rawLinks) {
    if (raw is! Map) {
      _log.warn('link row is not an object');
      continue;
    }
    final Map<String, dynamic> map;
    try {
      map = Map<String, dynamic>.from(raw);
    } catch (e) {
      _log.warn(
        'link row is not an object',
        fields: {'error': redactException(e)},
      );
      continue;
    }
    final id = map['id'];
    if (id is! String || id.isEmpty) {
      _log.warn('link row has no id');
      continue;
    }

    final cipherRaw = map['cipher'];
    final cipherKnown = switch (cipherRaw) {
      null => true,
      final String value => fileCrypto.supportsLinkCipher(value),
      _ => false,
    };
    final cipher = cipherRaw is String && cipherRaw.isNotEmpty
        ? cipherRaw
        : null;

    Uint8List? linkKey;
    try {
      linkKey = fileCrypto.decryptLinkKey(map['encrypted_link_key'] as String);
    } catch (e) {
      _log.warn(
        'failed to decrypt link key',
        fields: {'error': redactException(e)},
      );
    }

    if (!cipherKnown) {
      items.add(
        _undecryptableRow(
          map,
          id,
          linkKey,
          fileCrypto,
          LinkUndecryptable.unknownCipher,
        ),
      );
      continue;
    }

    if (linkKey == null) {
      items.add(
        _undecryptableRow(
          map,
          id,
          null,
          fileCrypto,
          LinkUndecryptable.decryptFailed,
        ),
      );
      continue;
    }

    try {
      final name = fileCrypto.decryptWithLinkKey(
        encryptedHex: map['encrypted_name'] as String,
        linkKey: linkKey,
        cipher: cipher,
      );
      final inlineCiphertext = map['encrypted_thumbnail'] as String?;
      final hasThumbnail =
          map['has_thumbnail'] as bool? ??
          (inlineCiphertext?.isNotEmpty ?? false);

      items.add(
        LinkItem(
          id: id,
          fileId: map['file_id'] as String? ?? '',
          name: name,
          mime: map['file_mime'] as String? ?? '',
          fileSize: map['file_size'] as int?,
          downloads: map['downloads'] as int? ?? 0,
          createdAt: map['created_at'] as int? ?? 0,
          expiresAt: map['expires_at'] as int?,
          linkKeyHex: fileCrypto.hexEncodeKey(linkKey),
        ),
      );
      if (hasThumbnail) {
        thumbnails.add(
          _loadThumbnail(
            id,
            linkKey,
            cipher,
            inlineCiphertext,
            fileCrypto,
            client,
          ),
        );
      }
    } catch (e) {
      _log.warn(
        'failed to decrypt link',
        fields: {'error': redactException(e)},
      );
      items.add(
        _undecryptableRow(
          map,
          id,
          linkKey,
          fileCrypto,
          LinkUndecryptable.decryptFailed,
        ),
      );
    }
  }

  return LoadedLinks(items: items, thumbnails: thumbnails);
}

LinkItem _undecryptableRow(
  Map<String, dynamic> map,
  String id,
  Uint8List? linkKey,
  FileCrypto fileCrypto,
  LinkUndecryptable reason,
) {
  return LinkItem(
    id: id,
    fileId: map['file_id'] as String? ?? '',
    name: '',
    mime: map['file_mime'] as String? ?? '',
    fileSize: map['file_size'] as int?,
    downloads: map['downloads'] as int? ?? 0,
    createdAt: map['created_at'] as int? ?? 0,
    expiresAt: map['expires_at'] as int?,
    linkKeyHex: linkKey == null ? '' : fileCrypto.hexEncodeKey(linkKey),
    undecryptable: reason,
  );
}

/// Resolve one link's thumbnail off the listing path: decrypt the
/// inline ciphertext when the server sent it (older servers), fetch the
/// metadata route otherwise.
Future<(String, Uint8List)?> _loadThumbnail(
  String linkId,
  Uint8List linkKey,
  String? cipher,
  String? inlineCiphertext,
  FileCrypto fileCrypto,
  ApiClient client,
) async {
  try {
    var ciphertext = inlineCiphertext;
    if (ciphertext == null || ciphertext.isEmpty) {
      final metadata = await client.links.metadata(linkId);
      ciphertext = metadata['encrypted_thumbnail'] as String?;
    }
    if (ciphertext == null || ciphertext.isEmpty) return null;

    final dataUrl = fileCrypto.decryptWithLinkKey(
      encryptedHex: ciphertext,
      linkKey: linkKey,
      cipher: cipher,
    );
    final bytes = ThumbnailLoader.decodeDataUrl(dataUrl);
    if (bytes == null) return null;

    return (linkId, bytes);
  } catch (e) {
    _log.warn(
      'failed to load link thumbnail',
      fields: {'error': redactException(e)},
    );
    return null;
  }
}
