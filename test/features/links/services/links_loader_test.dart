import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoodik_app/core/api/api_client.dart';
import 'package:hoodik_app/core/crypto/crypto_service.dart';
import 'package:hoodik_app/core/crypto/file_crypto.dart';
import 'package:hoodik_app/features/links/screens/link_tile.dart';
import 'package:hoodik_app/features/links/services/links_loader.dart';
import 'package:hoodik_app/l10n/generated/app_localizations.dart';
import 'package:hoodik_app/src/rust/frb_generated.dart';

class _Links extends Fake implements LinksClient {
  int metadataCalls = 0;

  @override
  Future<Map<String, dynamic>> metadata(String linkId) async {
    metadataCalls += 1;
    return const {};
  }
}

class _Api extends Fake implements ApiClient {
  _Api(this._links);

  final LinksClient _links;

  @override
  LinksClient get links => _links;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async => await RustLib.init());

  const crypto = CryptoService();
  late FileCrypto fileCrypto;
  late String wrapPublic;
  late _Links links;
  late _Api api;

  setUp(() {
    final identity = crypto.generateEd25519KeyPair();
    final wrapping = crypto.generateWrappingKeyPair();
    wrapPublic = wrapping.publicPem;
    fileCrypto = FileCrypto(
      privateKeyPem: identity.privatePem,
      wrappingPrivateKeyPem: wrapping.privatePem,
    );
    links = _Links();
    api = _Api(links);
  });

  Map<String, dynamic> row({
    required Uint8List linkKey,
    required String name,
    String? cipher,
    String id = 'link-1',
    bool hasThumbnail = false,
  }) {
    return {
      'id': id,
      'file_id': 'file-1',
      'encrypted_link_key': fileCrypto.encryptLinkKey(
        linkKey: linkKey,
        publicKeyPem: wrapPublic,
      ),
      'encrypted_name': fileCrypto.encryptWithLinkKey(
        text: name,
        linkKey: linkKey,
        cipher: cipher,
      ),
      'file_mime': 'image/jpeg',
      'file_size': 20,
      'downloads': 2,
      'created_at': 1700000000,
      'has_thumbnail': hasThumbnail,
      'cipher': ?cipher,
    };
  }

  LoadedLinks load(List<dynamic> raw) =>
      decryptLinkListing(rawLinks: raw, fileCrypto: fileCrypto, client: api);

  final en = lookupAppLocalizations(const Locale('en'));

  test('a payload with cipher aegis256 decrypts', () {
    final linkKey = crypto.generateSymmetricKey(cipher: 'aegis256');
    final loaded = load([
      row(linkKey: linkKey, name: 'aegis.jpg', cipher: 'aegis256'),
    ]);

    expect(loaded.items, hasLength(1));
    expect(loaded.items.single.name, 'aegis.jpg');
    expect(loaded.items.single.undecryptable, isNull);
    expect(loaded.items.single.linkKeyHex, crypto.hexEncode(linkKey));
  });

  test('an aegis256 thumbnail decrypts with the link cipher', () async {
    final linkKey = crypto.generateSymmetricKey(cipher: 'aegis256');
    const dataUrl = 'data:image/jpeg;base64,aGVsbG8=';
    final payload = row(
      linkKey: linkKey,
      name: 'pic.jpg',
      cipher: 'aegis256',
      hasThumbnail: true,
    );
    payload['encrypted_thumbnail'] = fileCrypto.encryptWithLinkKey(
      text: dataUrl,
      linkKey: linkKey,
      cipher: 'aegis256',
    );

    final loaded = load([payload]);
    expect(loaded.thumbnails, hasLength(1));
    final resolved = await loaded.thumbnails.single;
    expect(resolved?.$1, 'link-1');
    expect(resolved?.$2, isNotEmpty);
    expect(links.metadataCalls, 0);
  });

  test('a payload with a null cipher decrypts as ascon128a', () {
    final linkKey = fileCrypto.generateLinkKey();
    final loaded = load([row(linkKey: linkKey, name: 'legacy.jpg')]);

    expect(loaded.items.single.name, 'legacy.jpg');
    expect(loaded.items.single.undecryptable, isNull);
    expect(loaded.items.single.canCopyUrl, isTrue);
  });

  test('an unknown cipher yields an undecryptable row', () {
    final linkKey = fileCrypto.generateLinkKey();
    final loaded = load([
      {
        ...row(linkKey: linkKey, name: 'secret.jpg', hasThumbnail: true),
        'cipher': 'xchacha20',
      },
    ]);

    expect(loaded.items, hasLength(1));
    final item = loaded.items.single;
    expect(item.undecryptable, LinkUndecryptable.unknownCipher);
    expect(item.name, isNot('secret.jpg'));
    expect(item.displayName(en), 'Encrypted link (update the app to view)');
    expect(item.canCopyUrl, isTrue);
    expect(loaded.thumbnails, isEmpty);
    expect(links.metadataCalls, 0);
  });

  test('a decrypt failure stays in the list next to a good row', () {
    final goodKey = fileCrypto.generateLinkKey();
    final badKey = fileCrypto.generateLinkKey();
    final bad = row(linkKey: badKey, name: 'nope.jpg', id: 'bad');
    bad['encrypted_name'] = '00';

    final loaded = load([
      bad,
      row(linkKey: goodKey, name: 'ok.jpg', id: 'good'),
    ]);

    expect(loaded.items, hasLength(2));
    expect(loaded.items[0].id, 'bad');
    expect(loaded.items[0].undecryptable, LinkUndecryptable.decryptFailed);
    expect(loaded.items[0].displayName(en), 'Could not decrypt link');
    expect(loaded.items[0].canCopyUrl, isTrue);
    expect(loaded.items[1].name, 'ok.jpg');
    expect(loaded.items[1].undecryptable, isNull);
  });

  test('a link key that does not unwrap stays listed without a url', () {
    final loaded = load([
      {
        'id': 'broken',
        'file_id': 'file-1',
        'encrypted_link_key': 'not-a-blob',
        'encrypted_name': '00',
        'downloads': 0,
        'created_at': 1,
      },
    ]);

    final item = loaded.items.single;
    expect(item.undecryptable, LinkUndecryptable.decryptFailed);
    expect(item.canCopyUrl, isFalse);
    expect(item.displayName(en), 'Could not decrypt link');
  });
}
