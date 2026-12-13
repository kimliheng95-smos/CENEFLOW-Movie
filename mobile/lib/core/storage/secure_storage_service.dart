import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../constants/storage_keys.dart';

class SecureStorageService {
  final FlutterSecureStorage _storage;

  SecureStorageService([FlutterSecureStorage? storage])
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  Future<void> saveToken(String token) =>
      _storage.write(key: StorageKeys.authToken, value: token);

  Future<String?> getToken() => _storage.read(key: StorageKeys.authToken);

  Future<void> clearToken() => _storage.delete(key: StorageKeys.authToken);

  Future<void> saveUserJson(String json) =>
      _storage.write(key: StorageKeys.cachedUserJson, value: json);

  Future<String?> getUserJson() =>
      _storage.read(key: StorageKeys.cachedUserJson);

  Future<void> clearAll() => _storage.deleteAll();
}
