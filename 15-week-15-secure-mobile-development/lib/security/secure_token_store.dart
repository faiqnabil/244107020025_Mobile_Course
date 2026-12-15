import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Kontrak penyimpanan token agar mudah diuji dan diganti implementasinya.
abstract interface class TokenStore {
  Future<void> save({required String access, required String refresh});
  Future<String?> readAccess();
  Future<String?> readRefresh();
  Future<void> clear();
}

/// Implementasi aman berbasis Android Keystore / iOS Keychain.
///
/// Pada flutter_secure_storage 11.x opsi `encryptedSharedPreferences` sudah
/// dihapus; default `AndroidOptions()` memakai RSA-OAEP + AES-GCM.
class SecureTokenStore implements TokenStore {
  SecureTokenStore({FlutterSecureStorage? storage})
    : _storage = storage ?? defaultStorage;

  final FlutterSecureStorage _storage;

  static const FlutterSecureStorage defaultStorage = FlutterSecureStorage(
    aOptions: AndroidOptions(
      resetOnError: true,
      migrateOnAlgorithmChange: true,
      preferencesKeyPrefix: 'secure_campus_notes',
    ),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  static const String accessKey = 'access_token';
  static const String refreshKey = 'refresh_token';

  @override
  Future<void> save({required String access, required String refresh}) async {
    await _storage.write(key: accessKey, value: access);
    await _storage.write(key: refreshKey, value: refresh);
  }

  @override
  Future<String?> readAccess() => _storage.read(key: accessKey);

  @override
  Future<String?> readRefresh() => _storage.read(key: refreshKey);

  @override
  Future<void> clear() async {
    await _storage.delete(key: accessKey);
    await _storage.delete(key: refreshKey);
  }
}
