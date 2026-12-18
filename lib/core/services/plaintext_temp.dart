import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

const plaintextTempDirName = 'hoodik_plaintext';

/// Override for tests. Null in production (uses [getTemporaryDirectory]).
Directory? plaintextTempRootOverride;

/// `{temp}/hoodik_plaintext/`. Created if missing.
Future<Directory> plaintextTempDirectory() async {
  final root = plaintextTempRootOverride ?? await getTemporaryDirectory();
  final dir = Directory(p.join(root.path, plaintextTempDirName));
  if (!await dir.exists()) {
    await dir.create(recursive: true);
  }
  return dir;
}

/// Sanitize a single path segment so it cannot traverse directories or
/// contain path separators, NUL bytes, or dot-only names.
String _sanitizeSegment(String raw, {required String fallback}) {
  final cleaned = raw.replaceAll(RegExp(r'[/\\\x00]'), '_').trim();
  if (cleaned.isEmpty || cleaned == '.' || cleaned == '..') {
    return fallback;
  }
  return cleaned;
}

/// Unique path for a decrypted file: `{dir}/{fileId}/{basename}`.
///
/// Keeping [fileId] as a subdirectory preserves the clean display [basename]
/// for platform share/export sheets while preventing collisions between two
/// files that share a display name.
Future<String> plaintextTempPath({
  required String fileId,
  required String basename,
}) async {
  final dir = await plaintextTempDirectory();
  final safeId = _sanitizeSegment(fileId, fallback: 'unknown');
  final safeName = _sanitizeSegment(basename, fallback: 'file');
  final fileDir = Directory(p.join(dir.path, safeId));
  if (!await fileDir.exists()) {
    await fileDir.create(recursive: true);
  }
  return p.join(fileDir.path, safeName);
}

/// Delete a staged plaintext temp file and remove its parent `{fileId}`
/// subdirectory if it is inside `hoodik_plaintext/` and now empty.
///
/// Best-effort: never throws.
Future<void> deletePlaintextTempFile(String path) async {
  try {
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
    final root = plaintextTempRootOverride ?? await getTemporaryDirectory();
    final baseDir = p.normalize(p.join(root.path, plaintextTempDirName));
    final parentDir = file.parent;
    final normalizedParent = p.normalize(parentDir.path);
    if (normalizedParent != baseDir && p.isWithin(baseDir, normalizedParent)) {
      if (await parentDir.exists()) {
        final hasEntries = await parentDir
            .list(followLinks: false)
            .any((_) => true);
        if (!hasEntries) {
          await parentDir.delete();
        }
      }
    }
  } catch (_) {}
}

/// Delete and recreate the plaintext temp directory, clearing both per-file
/// subdirectories and any legacy flat temp files. Best-effort: never throws
/// into startup or logout.
Future<void> sweepPlaintextTemp() async {
  try {
    final root = plaintextTempRootOverride ?? await getTemporaryDirectory();
    final dir = Directory(p.join(root.path, plaintextTempDirName));
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
    await dir.create(recursive: true);
  } catch (_) {}
}
