import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hoodik_app/core/crypto/crypto_service.dart';
import 'package:hoodik_app/core/crypto/file_crypto.dart';
import 'package:hoodik_app/src/rust/frb_generated.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async => await RustLib.init());

  const crypto = CryptoService();

  group('link key wrap (curve25519 account)', () {
    test('encrypt/decrypt roundtrips the owner copy via the hybrid wrap', () {
      final identity = crypto.generateEd25519KeyPair();
      final wrapping = crypto.generateWrappingKeyPair();

      final fileCrypto = FileCrypto(
        privateKeyPem: identity.privatePem,
        wrappingPrivateKeyPem: wrapping.privatePem,
      );

      final linkKey = fileCrypto.generateLinkKey();
      final encrypted = fileCrypto.encryptLinkKey(
        linkKey: linkKey,
        publicKeyPem: wrapping.publicPem,
      );

      expect(fileCrypto.decryptLinkKey(encrypted), equals(linkKey));
    });

    test('decrypt with a mismatched wrapping key throws', () {
      final identity = crypto.generateEd25519KeyPair();
      final wrapping = crypto.generateWrappingKeyPair();
      final other = crypto.generateWrappingKeyPair();

      final owner = FileCrypto(
        privateKeyPem: identity.privatePem,
        wrappingPrivateKeyPem: wrapping.privatePem,
      );
      final encrypted = owner.encryptLinkKey(
        linkKey: owner.generateLinkKey(),
        publicKeyPem: wrapping.publicPem,
      );

      final wrong = FileCrypto(
        privateKeyPem: identity.privatePem,
        wrappingPrivateKeyPem: other.privatePem,
      );
      expect(() => wrong.decryptLinkKey(encrypted), throwsA(anything));
    });
  });

  group('chunk crypto (tagged chunk format)', () {
    final fileCrypto = FileCrypto();

    test(
      'chunks round-trip and identical plaintext never repeats ciphertext',
      () {
        final key = fileCrypto.generateFileKey();
        final plaintext = Uint8List.fromList(List.filled(64, 0x41));

        final chunk1 = fileCrypto.encryptChunk(
          data: plaintext,
          fileKey: key,
          cipher: 'aegis128l',
          chunkIndex: 1,
          totalChunks: 3,
        );
        final chunk2 = fileCrypto.encryptChunk(
          data: plaintext,
          fileKey: key,
          cipher: 'aegis128l',
          chunkIndex: 2,
          totalChunks: 3,
        );
        expect(chunk1, isNot(equals(chunk2)));

        // The same index twice still differs: every call draws a fresh nonce.
        final chunk1Again = fileCrypto.encryptChunk(
          data: plaintext,
          fileKey: key,
          cipher: 'aegis128l',
          chunkIndex: 1,
          totalChunks: 3,
        );
        expect(chunk1Again, isNot(equals(chunk1)));

        for (final (index, chunk) in [(1, chunk1), (2, chunk2)]) {
          expect(
            fileCrypto.decryptChunk(
              data: chunk,
              fileKey: key,
              cipher: 'aegis128l',
              chunkIndex: index,
              totalChunks: 3,
            ),
            equals(plaintext),
          );
        }
      },
    );

    test('a legacy fixed-nonce chunk still decrypts via the fallback', () {
      final key = fileCrypto.generateFileKey();
      final plaintext = Uint8List.fromList(List.filled(64, 0x43));

      // Files uploaded before per-chunk nonces encrypted every chunk with the
      // key blob as-is; a non-zero index must still recover them.
      final legacy = crypto.symmetricEncrypt(
        cipher: 'aegis128l',
        key: key,
        plaintext: plaintext,
      );
      expect(
        fileCrypto.decryptChunk(
          data: legacy,
          fileKey: key,
          cipher: 'aegis128l',
          chunkIndex: 3,
          totalChunks: 4,
        ),
        equals(plaintext),
      );
    });

    test('a chunk fed to the wrong index fails authentication', () {
      final key = fileCrypto.generateFileKey();
      final chunk = fileCrypto.encryptChunk(
        data: Uint8List.fromList(List.filled(64, 0x44)),
        fileKey: key,
        cipher: 'aegis128l',
        chunkIndex: 2,
        totalChunks: 6,
      );
      expect(
        () => fileCrypto.decryptChunk(
          data: chunk,
          fileKey: key,
          cipher: 'aegis128l',
          chunkIndex: 5,
          totalChunks: 6,
        ),
        throwsA(anything),
      );
    });

    test('a chunk fed the wrong chunk count fails authentication', () {
      final key = fileCrypto.generateFileKey();
      final chunk = fileCrypto.encryptChunk(
        data: Uint8List.fromList(List.filled(64, 0x45)),
        fileKey: key,
        cipher: 'aegis128l',
        chunkIndex: 1,
        totalChunks: 3,
      );
      for (final total in [2, 4]) {
        expect(
          () => fileCrypto.decryptChunk(
            data: chunk,
            fileKey: key,
            cipher: 'aegis128l',
            chunkIndex: 1,
            totalChunks: total,
          ),
          throwsA(anything),
        );
      }
    });

    // Cross-client anchor for the tagged chunk layout: the same vector is
    // asserted in `cryptfns/src/cipher.rs` (chunk_golden_vector_decrypts) and
    // the web frontend's `web/tests/crypto-cipher.test.ts`. If any
    // implementation of the layout or its associated data drifts, one of the
    // three fails. Only decryption is pinned; the encryption nonce is random.
    test('cross-client golden chunk vector decrypts', () {
      final key = crypto.hexDecode(
        '000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f',
      );
      final chunk = crypto.hexDecode(
        '48444b43484b0002a0a1a2a3a4a5a6a7a8a9aaabacadaeaf'
        '555f6e84c13c89dd00b3fe3a08937b3a8568eb1fbdc286e675a515fb',
      );

      expect(
        fileCrypto.decryptChunk(
          data: chunk,
          fileKey: key,
          cipher: 'aegis128l',
          chunkIndex: 1,
          totalChunks: 3,
        ),
        equals(Uint8List.fromList('hoodik chunk'.codeUnits)),
      );
    });
  });

  group('metadata string crypto (per-string random nonces)', () {
    final fileCrypto = FileCrypto();

    test('encrypting the same name twice yields distinct ciphertext', () {
      final key = fileCrypto.generateFileKey();

      final first = fileCrypto.encryptFileName(
        name: 'report あいうえお.pdf',
        fileKey: key,
        cipher: 'aegis128l',
      );
      final second = fileCrypto.encryptFileName(
        name: 'report あいうえお.pdf',
        fileKey: key,
        cipher: 'aegis128l',
      );
      expect(first, isNot(equals(second)));

      for (final encrypted in [first, second]) {
        expect(
          fileCrypto.decryptFileName(
            encryptedNameHex: encrypted,
            fileKey: key,
            cipher: 'aegis128l',
          ),
          'report あいうえお.pdf',
        );
      }
    });

    test('a legacy embedded-nonce name still decrypts via the fallback', () {
      final key = fileCrypto.generateFileKey();

      // Metadata written before per-string nonces encrypted with the key
      // blob as-is.
      final legacy = crypto.symmetricEncrypt(
        cipher: 'aegis128l',
        key: key,
        plaintext: Uint8List.fromList('old name.txt'.codeUnits),
      );
      expect(
        fileCrypto.decryptFileName(
          encryptedNameHex: crypto.hexEncode(legacy),
          fileKey: key,
          cipher: 'aegis128l',
        ),
        'old name.txt',
      );
    });

    test('aegis256 link metadata round-trips a 64-byte key', () {
      final linkKey = crypto.generateSymmetricKey(cipher: 'aegis256');
      expect(linkKey.length, 64);

      final encryptedName = fileCrypto.encryptWithLinkKey(
        text: 'shared.jpg',
        linkKey: linkKey,
        cipher: 'aegis256',
      );
      expect(
        fileCrypto.decryptWithLinkKey(
          encryptedHex: encryptedName,
          linkKey: linkKey,
          cipher: 'aegis256',
        ),
        'shared.jpg',
      );

      final fileKey = fileCrypto.generateFileKey(cipher: 'aegis256');
      final encryptedFileKey = fileCrypto.encryptFileKeyWithLinkKey(
        fileKey: fileKey,
        linkKey: linkKey,
        cipher: 'aegis256',
      );
      expect(
        fileCrypto.decryptFileKeyWithLinkKey(
          encryptedFileKey: encryptedFileKey,
          linkKey: linkKey,
          cipher: 'aegis256',
        ),
        equals(fileKey),
      );
    });

    test('a null cipher decrypts a legacy ascon128a link name', () {
      final linkKey = fileCrypto.generateLinkKey();
      expect(linkKey.length, 32);
      final encryptedName = fileCrypto.encryptWithLinkKey(
        text: 'legacy.txt',
        linkKey: linkKey,
      );
      expect(
        fileCrypto.decryptWithLinkKey(
          encryptedHex: encryptedName,
          linkKey: linkKey,
          cipher: null,
        ),
        'legacy.txt',
      );
    });

    test('a link key whose length does not match the cipher throws', () {
      final asconKey = fileCrypto.generateLinkKey();
      expect(
        () => fileCrypto.decryptWithLinkKey(
          encryptedHex: '00',
          linkKey: asconKey,
          cipher: 'aegis256',
        ),
        throwsA(
          isA<ArgumentError>().having(
            (e) => e.message.toString(),
            'message',
            contains('expects 64'),
          ),
        ),
      );

      final aegisKey = crypto.generateSymmetricKey(cipher: 'aegis256');
      expect(
        () => fileCrypto.decryptFileKeyWithLinkKey(
          encryptedFileKey: '00',
          linkKey: aegisKey,
          cipher: null,
        ),
        throwsA(
          isA<ArgumentError>().having(
            (e) => e.message.toString(),
            'message',
            contains('expects 32'),
          ),
        ),
      );
    });

    // encrypt_string layout: 32-byte nonce, then AEGIS-256 ciphertext.
    // The link key is 64 bytes. The string helper uses the first 32 as the
    // key and ignores the embedded nonce, same as cryptfns Cipher::encrypt_string.
    test('aegis256 link-name golden vector decrypts', () {
      final linkKey = crypto.hexDecode(
        '000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f'
        '202122232425262728292a2b2c2d2e2f303132333435363738393a3b3c3d3e3f',
      );
      const blobHex =
          'a0a1a2a3a4a5a6a7a8a9aaabacadaeafb0b1b2b3b4b5b6b7b8b9babbbcbdbebf'
          '63aa5f660dc23ca836f5914a4d5fdbcb148c34b626eebedad14f';

      expect(
        fileCrypto.decryptWithLinkKey(
          encryptedHex: blobHex,
          linkKey: linkKey,
          cipher: 'aegis256',
        ),
        'hoodik.txt',
      );
    });

    test('link metadata roundtrips through the link key', () {
      final linkKey = fileCrypto.generateLinkKey();
      final fileKey = fileCrypto.generateFileKey();

      final encryptedName = fileCrypto.encryptWithLinkKey(
        text: 'shared.jpg',
        linkKey: linkKey,
      );
      expect(
        fileCrypto.decryptWithLinkKey(
          encryptedHex: encryptedName,
          linkKey: linkKey,
        ),
        'shared.jpg',
      );

      final encryptedFileKey = fileCrypto.encryptFileKeyWithLinkKey(
        fileKey: fileKey,
        linkKey: linkKey,
      );
      expect(
        fileCrypto.decryptFileKeyWithLinkKey(
          encryptedFileKey: encryptedFileKey,
          linkKey: linkKey,
        ),
        equals(fileKey),
      );
    });

    // Cross-client anchor: the same vector is asserted in
    // `cryptfns/src/cipher.rs` (string_golden_vector_decrypts) and the web
    // frontend's `web/tests/crypto-cipher.test.ts`. If any client's
    // nonce-prepend format drifts, one of the three fails.
    test('cross-client golden vector decrypts', () {
      final key = crypto.hexDecode(
        '000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f',
      );
      const blobHex =
          'a0a1a2a3a4a5a6a7a8a9aaabacadaeaf'
          'bbe8a3087cc12efc536324b18fb194d014ab82478e8e43951d2d';

      expect(
        fileCrypto.decryptFileName(
          encryptedNameHex: blobHex,
          fileKey: key,
          cipher: 'ascon128a',
        ),
        'hoodik.txt',
      );
    });
  });
}
