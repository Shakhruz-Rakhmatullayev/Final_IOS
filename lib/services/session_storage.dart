import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Keeps the signed-in user's email in encrypted storage: the iOS Keychain
/// or the Android KeyStore (via flutter_secure_storage), never in plain
/// SharedPreferences. It is read in `main()` before `runApp()`, so a user who
/// is still signed in skips the Login screen after a force-quit.
class SessionStorage {
  SessionStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _emailKey = 'session_email';

  final FlutterSecureStorage _storage;

  /// The saved email, or null when nobody is signed in. A Keychain error
  /// (for example on a fresh simulator) counts as signed out, not a crash.
  Future<String?> readEmail() async {
    try {
      return await _storage.read(key: _emailKey);
    } on Object {
      return null;
    }
  }

  Future<void> saveEmail(String email) =>
      _storage.write(key: _emailKey, value: email);

  Future<void> clear() => _storage.delete(key: _emailKey);
}
