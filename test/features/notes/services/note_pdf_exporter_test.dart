import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hoodik_app/features/notes/services/note_pdf_exporter.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('offline PDF font bundling', () {
    const expectedFonts = [
      'google_fonts/NotoSans-Regular.ttf',
      'google_fonts/NotoSans-Bold.ttf',
      'google_fonts/NotoSans-Italic.ttf',
      'google_fonts/NotoSans-BoldItalic.ttf',
      'google_fonts/JetBrainsMono-Regular.ttf',
    ];

    test('all 5 printing PdfGoogleFonts TTF assets are bundled locally', () {
      for (final path in expectedFonts) {
        final file = File(path);
        expect(file.existsSync(), isTrue, reason: 'Missing bundled font $path');
        final bytes = file.readAsBytesSync();
        expect(
          bytes.length,
          greaterThan(10000),
          reason: 'Font $path is too small',
        );
        // TrueType (00 01 00 00) or OpenType CFF (OTTO) header.
        final isTtf =
            bytes[0] == 0x00 &&
            bytes[1] == 0x01 &&
            bytes[2] == 0x00 &&
            bytes[3] == 0x00;
        final isOtf =
            bytes[0] == 0x4F &&
            bytes[1] == 0x54 &&
            bytes[2] == 0x54 &&
            bytes[3] == 0x4F;
        expect(isTtf || isOtf, isTrue, reason: '$path is not a valid TTF/OTF');
      }
    });

    test('builds a valid PDF offline using bundled fonts', () async {
      final bytes = await buildNotePdfForTest(
        markdown: '# Hello\n\nSome **bold** and *italic* text with `code`.',
        fileName: 'sample.md',
      );
      expect(bytes, isNotEmpty);
      expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
    });
  });

  group('loadPdfFontWithFallback', () {
    test('returns the loaded font when loader succeeds', () async {
      final expected = pw.Font.times();
      final font = await loadPdfFontWithFallback(
        () async => expected,
        fallback: pw.Font.helvetica,
      );
      expect(font, same(expected));
    });

    test('returns fallback font when loader times out', () async {
      final fallback = pw.Font.helvetica();
      final neverCompletes = Completer<pw.Font>();
      final font = await loadPdfFontWithFallback(
        () => neverCompletes.future,
        fallback: () => fallback,
        timeout: const Duration(milliseconds: 20),
      );
      expect(font, same(fallback));
    });

    test('returns fallback font when loader throws', () async {
      final fallback = pw.Font.courier();
      final font = await loadPdfFontWithFallback(
        () async => throw const SocketException('offline'),
        fallback: () => fallback,
      );
      expect(font, same(fallback));
    });
  });
}
