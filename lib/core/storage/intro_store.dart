import 'secure_store.dart';

/// Whether the introductory screens were shown on this device.
abstract interface class IntroStore {
  Future<bool> isSeen();
  Future<void> markSeen();
}

/// Kept in the one store the app has. Not a secret, but a second storage
/// package for a single flag is not worth it.
class SecureIntroStore implements IntroStore {
  SecureIntroStore(this._store);

  static const key = 'florex.intro.seen';

  final SecureStore _store;

  @override
  Future<bool> isSeen() async => await _store.read(key) != null;

  @override
  Future<void> markSeen() => _store.write(key, '1');
}
