/// `login/start` is missing, or its body is not a usable sign-in method.
///
/// The password is not sent. The sign-in screen tells the user to update
/// the server.
class SecureSignInUnsupported implements Exception {
  const SecureSignInUnsupported();

  @override
  String toString() =>
      'This server does not support secure sign-in. Update the server and try again.';
}

/// This device already knows the account signs in with OPAQUE, and the
/// server asked for the older password method instead.
///
/// The password is not sent.
class OpaqueLoginRefused implements Exception {
  const OpaqueLoginRefused();

  @override
  String toString() =>
      'This account uses secure sign-in, but the server asked to send your password. Sign-in was stopped.';
}

/// The server asked for the older password sign-in, and the caller has
/// not confirmed that this account still uses it.
///
/// The password is not sent. The sign-in screen asks, then retries with
/// `allowLegacyPassword: true`.
class LegacyPasswordLoginRequired implements Exception {
  const LegacyPasswordLoginRequired();

  @override
  String toString() =>
      'This server asks for the older sign-in method, which sends your password to the server.';
}
