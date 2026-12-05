import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'secure_store.dart';

/// [SecureStore] on the platform keystore: Keychain on iOS (available after
/// first unlock, not synced to iCloud), encrypted storage on Android.
/// Tokens are never written to shared preferences or files.
class FlutterSecureStore implements SecureStore {
  FlutterSecureStore([FlutterSecureStorage? storage])
      : _storage = storage ??
            const FlutterSecureStorage(
              iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device),
            );

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) => _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}
