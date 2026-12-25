import 'secure_store.dart';

/// The `X-Cart-Token` of a cart an older app version built for a guest. There
/// is no guest cart any more, so nothing writes one: it is read once to merge
/// that cart into the customer's, then deleted.
abstract interface class CartTokenStore {
  Future<String?> read();
  Future<void> clear();
}

class SecureCartTokenStore implements CartTokenStore {
  SecureCartTokenStore(this._store);

  static const key = 'florex.cart.token';

  final SecureStore _store;

  @override
  Future<String?> read() => _store.read(key);

  @override
  Future<void> clear() => _store.delete(key);
}
