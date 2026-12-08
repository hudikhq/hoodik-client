import 'dart:convert';

import '../crypto/crypto_service.dart';
import '../storage/database.dart';
import '../utils/l10n_lookup.dart';

/// The unlocked private key does not match the public key on the account.
///
/// Writes stop here. The user signs in again so this device picks up the
/// current key.
class OwnKeyMismatchException implements Exception {
  const OwnKeyMismatchException();

  @override
  String toString() => ambientL10n.ownKeyMismatchSignInAgain;
}

/// `pubkey` and `wrapping_pubkey` from one account refresh.
///
/// A null field means the server omitted it.
class ServerKeySnapshot {
  const ServerKeySnapshot({this.publicKey, this.wrappingPublicKey});

  final String? publicKey;
  final String? wrappingPublicKey;
}

class _DerivedKey {
  const _DerivedKey(this.pem, this.fingerprint);

  final String pem;
  final String? fingerprint;
}

/// Derives the public key this device wraps its own data to.
///
/// Curve accounts use the hybrid wrapping public key from the unlocked
/// wrapping private key. Legacy RSA accounts use the RSA public key from
/// the unlocked identity private key. The result is cached for one account
/// and one private key.
///
/// Wrapping public keys are `HOODIK WRAPPING KEY` containers.
/// [CryptoService.spkiFingerprint] only accepts an SPKI `PUBLIC KEY`, so
/// those containers are compared by a SHA-256 of the decoded body. That
/// ignores PEM line breaks. RSA keys are compared with
/// [CryptoService.rsaFingerprintPublic], which also ignores PEM armor.
///
/// When the account row differs, [refreshAccount] runs once. If the
/// refreshed key still differs, this throws [OwnKeyMismatchException] and
/// returns neither key. A locked session (no private key) returns null.
class OwnWrappingKey {
  OwnWrappingKey(this._crypto);

  final CryptoService _crypto;

  String? _accountId;
  String? _private;
  String? _rowTag;
  String? _derived;

  void clear() {
    _accountId = null;
    _private = null;
    _rowTag = null;
    _derived = null;
  }

  Future<String?> resolve({
    required Account? account,
    required String? wrappingPrivateKey,
    required String? identityPrivateKey,
    required Future<ServerKeySnapshot?> Function() refreshAccount,
  }) async {
    if (account == null) return null;

    final wrapping = _nonEmpty(wrappingPrivateKey);
    final identity = _nonEmpty(identityPrivateKey);
    if (wrapping == null && identity == null) return null;

    final curve = wrapping != null;
    final private = wrapping ?? identity!;
    // Hash, not the PEM. The cache must not keep the private key after lock.
    final privateId = _crypto.sha256(data: utf8.encode(private));
    final rowMaterial = curve ? account.wrappingPublicKey : account.publicKey;
    final rowTag = _tag(rowMaterial, curve: curve);
    if (_accountId == account.id &&
        _private == privateId &&
        _rowTag == rowTag &&
        rowTag.isNotEmpty &&
        _derived != null) {
      return _derived;
    }

    final derived = _derive(private, curve: curve);
    if (_matches(derived, rowMaterial, curve: curve)) {
      _store(account.id, privateId, rowTag, derived.pem);
      return derived.pem;
    }

    final refreshed = await refreshAccount();
    if (refreshed == null) throw const OwnKeyMismatchException();
    final fresh = curve ? refreshed.wrappingPublicKey : refreshed.publicKey;
    if (!_matches(derived, fresh, curve: curve)) {
      clear();
      throw const OwnKeyMismatchException();
    }
    _store(account.id, privateId, _tag(fresh, curve: curve), derived.pem);
    return derived.pem;
  }

  String? _nonEmpty(String? value) {
    if (value == null || value.isEmpty) return null;
    return value;
  }

  _DerivedKey _derive(String private, {required bool curve}) {
    try {
      if (curve) {
        return _DerivedKey(
          _crypto.wrappingPublicFromPrivate(privatePem: private),
          null,
        );
      }
      final info = _crypto.rsaPublicFromPrivate(privateKeyPem: private);
      return _DerivedKey(info.publicKeyPem, info.fingerprint);
    } catch (_) {
      throw const OwnKeyMismatchException();
    }
  }

  bool _matches(_DerivedKey derived, String? row, {required bool curve}) {
    if (row == null || row.isEmpty) return false;
    if (curve) {
      final left = _containerHash(derived.pem);
      final right = _containerHash(row);
      return left != null && left == right;
    }
    final fingerprint = derived.fingerprint;
    if (fingerprint == null) return false;
    try {
      return _crypto.rsaFingerprintPublic(publicKeyPem: row) == fingerprint;
    } catch (_) {
      return false;
    }
  }

  String _tag(String? pem, {required bool curve}) {
    if (pem == null || pem.isEmpty) return '';
    if (curve) return _containerHash(pem) ?? '';
    try {
      return _crypto.rsaFingerprintPublic(publicKeyPem: pem);
    } catch (_) {
      return '';
    }
  }

  /// SHA-256 of the decoded PEM body. Line breaks and armor do not change it.
  String? _containerHash(String pem) {
    try {
      final body = pem
          .split(RegExp(r'\r?\n'))
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty && !line.startsWith('-----'))
          .join();
      if (body.isEmpty) return null;
      return _crypto.sha256(data: base64.decode(body));
    } catch (_) {
      return null;
    }
  }

  void _store(String accountId, String private, String rowTag, String derived) {
    _accountId = accountId;
    _private = private;
    _rowTag = rowTag;
    _derived = derived;
  }
}
