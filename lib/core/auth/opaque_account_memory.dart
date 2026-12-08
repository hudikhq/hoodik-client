import 'package:shared_preferences/shared_preferences.dart';

/// Device-local record of accounts that sign in with OPAQUE.
///
/// The key is the account id (`${server.id}_${email}` in lower case), the
/// same id the account row uses. [SharedPreferences] is available on iOS,
/// Android, and macOS without extra entitlements. Logout and account
/// removal do not clear it, so a later sign-in on this device still knows
/// the account.
class OpaqueAccountMemory {
  OpaqueAccountMemory({SharedPreferences? preferences})
    : _preferences = preferences;

  /// Preferences key. Public so tests can seed and read the same list.
  static const storageKey = 'auth.opaqueAccounts';

  final SharedPreferences? _preferences;

  Future<SharedPreferences> _store() async =>
      _preferences ?? await SharedPreferences.getInstance();

  Future<bool> contains(String accountId) async {
    final prefs = await _store();
    return prefs.getStringList(storageKey)?.contains(accountId) ?? false;
  }

  /// Best effort. A failed write must not turn a sign-in, registration, or
  /// migration the server already accepted into an error; the next
  /// successful OPAQUE sign-in writes the marker again.
  Future<void> remember(String accountId) async {
    try {
      final prefs = await _store();
      final current = prefs.getStringList(storageKey) ?? const <String>[];
      if (current.contains(accountId)) return;
      await prefs.setStringList(storageKey, [...current, accountId]);
    } catch (_) {
      // Ignored on purpose, see above.
    }
  }
}
