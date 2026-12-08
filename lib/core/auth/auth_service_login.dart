part of 'auth_service.dart';

/// OPAQUE login handshake. The default calls [CryptoService]. Tests pass
/// a subclass when they need a finished login without a server to talk to.
class OpaqueLoginCrypto {
  const OpaqueLoginCrypto();

  rust.OpaqueClientStart start({
    required CryptoService crypto,
    required Uint8List password,
  }) {
    return crypto.opaqueClientLoginStart(password: password);
  }

  rust.OpaqueLoginFinish finish({
    required CryptoService crypto,
    required String loginState,
    required String credentialResponse,
    required Uint8List password,
    required int mCost,
    required int tCost,
    required int pCost,
  }) {
    return crypto.opaqueClientLoginFinish(
      loginState: loginState,
      credentialResponse: credentialResponse,
      password: password,
      mCost: mCost,
      tCost: tCost,
      pCost: pCost,
    );
  }
}

extension AuthServiceLogin on AuthService {
  /// Login with email + password + optional 2FA token.
  /// Cookies are handled automatically by the cookie jar.
  ///
  /// Curve accounts use the OPAQUE login, so the password stays on the
  /// device. The envelope is opened with the OPAQUE export_key.
  /// A legacy account gets `method: password` from `login/start`. That
  /// path runs only when [allowLegacyPassword] is true, which the sign-in
  /// screen sets after the user confirms. Auto-migration still runs on
  /// that login while the password is in hand.
  ///
  /// Anything other than exactly `opaque` or `password` throws
  /// [SecureSignInUnsupported] and does not send the password.
  Future<Account> login({
    required Server server,
    required String email,
    required String password,
    String? tfaToken,
    bool allowLegacyPassword = false,
  }) async {
    // Derive a stable account ID from server + email (known before login).
    final accountId = '${server.id}_${email.toLowerCase()}';
    final client = await _clientFactory(
      baseUrl: server.url,
      accountId: accountId,
    );

    // Local OPAQUE start, then the server says which method this account uses.
    final pwBytes = Uint8List.fromList(utf8.encode(password));
    final clientStart = _opaqueLogin.start(crypto: _crypto, password: pwBytes);
    final startResp = await client.auth.loginStart(
      email: email,
      credentialRequest: clientStart.message,
    );
    final method = startResp['method'];

    final AuthResponse authResp;
    rust.OpaqueLoginFinish? opaqueFinish;

    if (method == 'opaque') {
      final parsed = _readOpaqueStart(startResp);
      final finish = _opaqueLogin.finish(
        crypto: _crypto,
        loginState: clientStart.state,
        credentialResponse: parsed.credentialResponse,
        password: pwBytes,
        mCost: parsed.mCost,
        tCost: parsed.tCost,
        pCost: parsed.pCost,
      );
      opaqueFinish = finish;

      authResp = await client.auth.loginFinishOpaque(
        loginId: parsed.loginId,
        credentialFinalization: finish.finalization,
        token: tfaToken,
      );
    } else if (method == 'password') {
      // A known OPAQUE account never sends the password, even when the
      // caller has confirmed the older method for some other attempt.
      if (await _isKnownOpaqueAccount(accountId)) {
        throw const OpaqueLoginRefused();
      }
      if (!allowLegacyPassword) {
        throw const LegacyPasswordLoginRequired();
      }
      authResp = await client.auth.login(
        email: email,
        password: password,
        token: tfaToken,
      );
    } else {
      throw const SecureSignInUnsupported();
    }

    _log.info(
      'login: API returned 200',
      fields: {
        'has_enc_key': authResp.encryptedPrivateKey != null,
        'is_header_auth': authResp.isHeaderAuth,
        'method': method,
      },
    );

    if (authResp.isHeaderAuth) {
      client.useHeaderAuth = true;
      await _db.updateServerUseHeaderAuth(server.id, true);
    }

    if (!await client.hasSession) {
      _log.warn('login: no session established after API success');
      throw Exception('Login succeeded but no session was established');
    }
    _log.info('login: session established');

    final finalAccountId = accountId;
    final account = await _db.insertAccount(
      AccountsCompanion(
        id: Value(finalAccountId),
        serverId: Value(server.id),
        userId: Value(authResp.id ?? ''),
        email: Value(authResp.email ?? email),
        fingerprint: Value(authResp.fingerprint),
        publicKey: Value(authResp.pubkey),
        wrappingPublicKey: Value(authResp.wrappingPubkey),
        encryptedPrivateKey: Value(authResp.encryptedPrivateKey),
        quota: Value(authResp.quota),
        role: Value(authResp.role),
        isActive: const Value(true),
        lastUsedAt: Value(DateTime.now()),
      ),
    );
    _log.info(
      'login: account inserted',
      fields: {'account_id': finalAccountId},
    );

    await _db.setActiveAccount(finalAccountId);

    _activeServer = server;
    _activeAccount = account;
    _setActiveClient(client, authResp: authResp);

    if (method == 'opaque' && opaqueFinish != null) {
      await _opaqueAccounts.remember(accountId);
      // export_key crosses the binding as base64; it must be decoded the same
      // way here and at migration time or the envelope never opens (lockout).
      final exportKey = base64Decode(opaqueFinish.exportKey);
      final kek = _crypto.envelopeDeriveKek(exportKey: exportKey);
      final env = authResp.encryptedPrivateKey ?? '';
      if (env.isNotEmpty) {
        final bundle = _crypto.envelopeOpen(kek: kek, envelope: env);
        final decoded = decodeKeyBundle(bundle);
        _decryptedPrivateKey = decoded.identity;
        _decryptedWrappingPrivateKey = decoded.wrapping;
        _decryptedLegacyRsaPrivateKey = decoded.legacyRsa;
      } else {
        _decryptedPrivateKey = null;
        _decryptedWrappingPrivateKey = null;
        _decryptedLegacyRsaPrivateKey = null;
      }
    } else {
      // Legacy path: decrypt with password, then auto-migrate if needed.
      _decryptPrivateKeyFromAccount(
        encryptedPrivateKey: authResp.encryptedPrivateKey,
        password: password,
      );

      // Re-key legacy accounts on login while the plaintext password and the
      // decrypted RSA key are both in hand. The ceremony re-wraps every file
      // key to the hybrid wrapping key; on any failure it aborts and the account stays legacy.
      // Kept in lockstep with the web client.
      var migrated = false;
      if (AuthService.autoMigrationEnabled &&
          authResp.securityVersion == 0 &&
          _decryptedPrivateKey != null) {
        try {
          await _runMigrationCeremony(
            server: server,
            email: email,
            password: password,
            oldRsaPrivPem: _decryptedPrivateKey!,
          );
          migrated = true;
        } catch (e) {
          _log.warn(
            'auto-migration failed (account stays legacy)',
            fields: {'err': e.toString()},
          );
        }
      }
      if (migrated) {
        await _opaqueAccounts.remember(accountId);
      }
    }

    _log.info('login: completed');
    return account;
  }

  /// Attempt to decrypt the private key. If it fails we log the error but
  /// do not prevent login — the user can still browse the app, just without
  /// decrypted file names.
  void _decryptPrivateKeyFromAccount({
    required String? encryptedPrivateKey,
    required String password,
  }) {
    if (encryptedPrivateKey == null || encryptedPrivateKey.isEmpty) {
      _log.warn('no encrypted private key on account');
      _decryptedPrivateKey = null;
      _decryptedWrappingPrivateKey = null;
      _decryptedLegacyRsaPrivateKey = null;
      return;
    }
    try {
      _decryptedPrivateKey = _crypto.decryptPrivateKey(
        encryptedPrivateKeyHex: encryptedPrivateKey,
        password: password,
      );
      // A still-legacy account's RSA key is its identity key above; there is no
      // separate retained-RSA slot until the account migrates.
      _decryptedLegacyRsaPrivateKey = null;
      _log.info('private key decrypted');
    } catch (e) {
      _log.warn(
        'private key decryption failed',
        fields: {'error': redactException(e)},
      );
      _decryptedPrivateKey = null;
      _decryptedWrappingPrivateKey = null;
      _decryptedLegacyRsaPrivateKey = null;
    }
  }

  /// True when this device has already seen [accountId] sign in with OPAQUE.
  ///
  /// The stored marker is one source. A local account row with a wrapping
  /// public key is the other: curve accounts are registered and migrated
  /// with an OPAQUE password file on every server this app supports, so
  /// that row is an OPAQUE account even if it was saved before the marker
  /// existed. Seeing the row writes the marker, which outlives the row.
  Future<bool> _isKnownOpaqueAccount(String accountId) async {
    if (await _opaqueAccounts.contains(accountId)) return true;
    final row = await _db.getAccountById(accountId);
    final wrapping = row?.wrappingPublicKey;
    if (wrapping == null || wrapping.isEmpty) return false;
    await _opaqueAccounts.remember(accountId);
    return true;
  }
}

/// Fields `login/start` must carry when `method` is `opaque`.
/// Throws [SecureSignInUnsupported] when any of them is missing or the
/// wrong type, so a partial body cannot fall through to the password path.
({String loginId, String credentialResponse, int mCost, int tCost, int pCost})
_readOpaqueStart(Map<String, dynamic> start) {
  final loginId = start['login_id'];
  final credential = start['credential_response'];
  final ksf = start['ksf'];
  if (loginId is! String ||
      loginId.isEmpty ||
      credential is! String ||
      credential.isEmpty ||
      ksf is! Map) {
    throw const SecureSignInUnsupported();
  }
  final Map<String, dynamic> fields;
  try {
    fields = ksf.cast<String, dynamic>();
  } on TypeError {
    throw const SecureSignInUnsupported();
  }
  final mCost = fields['m_cost'];
  final tCost = fields['t_cost'];
  final pCost = fields['p_cost'];
  if (mCost is! num || tCost is! num || pCost is! num) {
    throw const SecureSignInUnsupported();
  }
  return (
    loginId: loginId,
    credentialResponse: credential,
    mCost: mCost.toInt(),
    tCost: tCost.toInt(),
    pCost: pCost.toInt(),
  );
}
