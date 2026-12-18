import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/presentation/async_value_x.dart';
import '../../../core/error/failure.dart';
import '../../auth/presentation/session_view_model.dart';
import 'wishlist_view_model.dart';

/// The ids a heart needs to know whether it is filled.
///
/// Empty for a guest - the wishlist lives on the server, so there is nothing
/// to show until the customer signs in, and no request is made for them.
final savedProductIdsProvider = Provider<Set<int>>((ref) {
  if (!ref.watch(isSignedInProvider)) return const {};
  final loaded = ref.watch(wishlistViewModelProvider).currentValue;
  return {for (final product in loaded?.items ?? const []) product.id};
});

/// Saves or unsaves a product, whichever the current state calls for.
///
/// Returns `UnauthenticatedFailure` for a guest so the caller can send them to
/// sign-in rather than silently doing nothing.
final wishlistToggleProvider = Provider<Future<Failure?> Function(int productId)>((ref) {
  return (productId) async {
    if (!ref.read(isSignedInProvider)) {
      return const UnauthenticatedFailure('Please sign in to save flowers to your wishlist.');
    }
    final wishlist = ref.read(wishlistViewModelProvider.notifier);
    return ref.read(savedProductIdsProvider).contains(productId)
        ? wishlist.remove(productId)
        : wishlist.add(productId);
  };
});
