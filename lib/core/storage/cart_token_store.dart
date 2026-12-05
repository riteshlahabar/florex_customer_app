import 'secure_store.dart';

/// The guest cart's opaque `X-Cart-Token`. It is the only thing protecting a
/// guest cart, so it is kept in secure storage like the session token.
abstract interface class CartTokenStore {
  Future<String?> read();
  Future<void> save(String token);
  Future<void> clear();
}

class SecureCartTokenStore implements CartTokenStore {
  SecureCartTokenStore(this._store);

  static const _key = 'florex.cart.token';

  final SecureStore _store;

  @override
  Future<String?> read() => _store.read(_key);

  @override
  Future<void> save(String token) => _store.write(_key, token);

  @override
  Future<void> clear() => _store.delete(_key);
}
