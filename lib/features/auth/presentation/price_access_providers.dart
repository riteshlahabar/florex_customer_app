import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/price_access.dart';
import 'session_view_model.dart';

/// Whether prices and buying are open to whoever is using the app.
final priceAccessProvider = Provider<PriceAccess>((ref) {
  final session = ref.watch(sessionViewModelProvider);
  if (session.value case final user?) return PriceAccess.of(user);
  return session.hasValue || session.hasError ? const PriceAccess.guest() : const PriceAccess.checking();
});

/// Whose prices the server would send; null while the session is being read.
typedef PriceScope = ({int? customerId, bool isOpen});

final priceScopeProvider = Provider<PriceScope?>(
  (ref) => ref.watch(
    priceAccessProvider.select(
      (access) => access.isChecking ? null : (customerId: access.customerId, isOpen: access.isOpen),
    ),
  ),
);

/// For every provider whose answer carries prices.
extension PriceScoped on Ref {
  /// Loads the provider again when the customer signs in or out, or is
  /// approved or suspended, so no price outlives the right to see it. Waits
  /// while the session is being read, so prices are asked for once, not twice.
  Future<void> watchPriceScope() {
    final scope = watch(priceScopeProvider);
    // Never completes: the provider is built again once the scope is known.
    return scope == null ? Completer<void>().future : Future<void>.value();
  }
}
