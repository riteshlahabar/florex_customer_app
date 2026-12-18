import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/presentation/widgets/toast.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../app/presentation/router/navigation.dart';
import '../../../wishlist/presentation/saved_products.dart';
import '../quick_add.dart';

/// The two things every product card can do, in one place so the home grid,
/// the listing, search results and the wishlist all behave identically.
///
/// A guest who taps the heart is sent to sign-in rather than shown an error.
mixin ProductCardActions {
  Future<bool> addToCart(BuildContext context, WidgetRef ref, String slug, String name) async {
    final failure = await ref.read(quickAddViewModelProvider.notifier).add(slug);
    if (!context.mounted) return false;
    return reportMutation(context, failure, successMessage: '$name added to cart');
  }

  Future<void> toggleWishlist(BuildContext context, WidgetRef ref, int productId) async {
    final wasSaved = ref.read(savedProductIdsProvider).contains(productId);
    final failure = await ref.read(wishlistToggleProvider)(productId);
    if (!context.mounted) return;

    if (failure is UnauthenticatedFailure) {
      showToast(context, failure.message);
      context.goTo(Routes.signIn);
      return;
    }
    reportMutation(
      context,
      failure,
      successMessage: wasSaved ? 'Removed from wishlist' : 'Added to wishlist',
    );
  }
}
