import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hoodik_app/core/services/plaintext_temp.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory root;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('hoodik_plain_test_');
    plaintextTempRootOverride = root;
  });

  tearDown(() async {
    plaintextTempRootOverride = null;
    if (await root.exists()) await root.delete(recursive: true);
  });

  test('paths live under hoodik_plaintext/{fileId}/{basename}', () async {
    final path = await plaintextTempPath(
      fileId: 'abc',
      basename: 'profile.ovpn',
    );
    expect(p.basename(path), 'profile.ovpn');
    expect(p.basename(p.dirname(path)), 'abc');
    expect(p.basename(p.dirname(p.dirname(path))), plaintextTempDirName);
  });

  test('two exports with the same display name do not overwrite', () async {
    final a = await plaintextTempPath(fileId: 'id-a', basename: 'photo.jpg');
    final b = await plaintextTempPath(fileId: 'id-b', basename: 'photo.jpg');
    expect(a, isNot(b));
    expect(p.basename(a), 'photo.jpg');
    expect(p.basename(b), 'photo.jpg');
    expect(p.dirname(a), isNot(p.dirname(b)));
  });

  test('sanitizes path traversal, separators, NUL, and dot names', () async {
    final baseDir = (await plaintextTempDirectory()).path;

    final traversal = await plaintextTempPath(
      fileId: '../../escape',
      basename: '../../etc/passwd',
    );
    expect(p.isWithin(baseDir, traversal), isTrue);
    expect(p.basename(traversal), isNot(contains('/')));
    expect(p.basename(traversal), isNot(contains('\\')));

    final withNul = await plaintextTempPath(
      fileId: 'id\x00bad',
      basename: 'secret\x00.txt',
    );
    expect(p.isWithin(baseDir, withNul), isTrue);
    expect(p.basename(withNul), isNot(contains('\x00')));

    for (final bad in ['', '   ', '.', '..']) {
      final res = await plaintextTempPath(fileId: bad, basename: bad);
      expect(p.isWithin(baseDir, res), isTrue);
      expect(p.basename(res), 'file');
      expect(p.basename(p.dirname(res)), 'unknown');
    }
  });

  test('deletePlaintextTempFile removes file and empty UUID subdir', () async {
    final path = await plaintextTempPath(
      fileId: 'uuid-1',
      basename: 'profile.ovpn',
    );
    await File(path).writeAsString('plain');
    final subDir = Directory(p.dirname(path));
    expect(subDir.existsSync(), isTrue);

    await deletePlaintextTempFile(path);

    expect(File(path).existsSync(), isFalse);
    expect(subDir.existsSync(), isFalse);
    expect((await plaintextTempDirectory()).existsSync(), isTrue);
  });

  test(
    'deletePlaintextTempFile keeps subdir when sibling file exists',
    () async {
      final a = await plaintextTempPath(
        fileId: 'uuid-2',
        basename: 'preview.pdf',
      );
      final b = await plaintextTempPath(fileId: 'uuid-2', basename: 'doc.pdf');
      await File(a).writeAsString('preview');
      await File(b).writeAsString('export');

      await deletePlaintextTempFile(b);

      expect(File(b).existsSync(), isFalse);
      expect(File(a).existsSync(), isTrue);
      expect(Directory(p.dirname(a)).existsSync(), isTrue);

      await deletePlaintextTempFile(a);
      expect(Directory(p.dirname(a)).existsSync(), isFalse);
    },
  );

  test(
    'deletePlaintextTempFile removes legacy flat file without deleting root',
    () async {
      final baseDir = await plaintextTempDirectory();
      final legacy = File(p.join(baseDir.path, 'oldid_note.md'));
      await legacy.writeAsString('old');

      await deletePlaintextTempFile(legacy.path);

      expect(legacy.existsSync(), isFalse);
      expect(baseDir.existsSync(), isTrue);
    },
  );

  test(
    'sweep removes nested subdirs and legacy flat files, leaves outside alone',
    () async {
      final inside = await plaintextTempPath(fileId: 'x', basename: 'a.txt');
      await File(inside).writeAsString('plain');
      final baseDir = await plaintextTempDirectory();
      final legacy = File(p.join(baseDir.path, 'legacy_b.txt'));
      await legacy.writeAsString('legacy');
      final outside = File(p.join(root.path, 'keep.txt'));
      await outside.writeAsString('stay');

      await sweepPlaintextTemp();

      expect(File(inside).existsSync(), isFalse);
      expect(Directory(p.dirname(inside)).existsSync(), isFalse);
      expect(legacy.existsSync(), isFalse);
      expect(outside.existsSync(), isTrue);
      final dir = await plaintextTempDirectory();
      expect(dir.existsSync(), isTrue);
    },
  );
}
