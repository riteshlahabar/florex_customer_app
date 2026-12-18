import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/error_mapper.dart';
import '../../../core/error/failure.dart';
import '../../cart/presentation/cart_view_model.dart';
import 'catalog_providers.dart';

/// Adds a product to the cart straight from a grid.
///
/// A card knows a product, not a variant, and the cart API takes a variant -
/// so this reads the product once and adds its default variant. A product with
/// real choices is better bought from its own page; this is the "ADD +" button
/// the design puts on the grid.
final quickAddToCartProvider = Provider<Future<Failure?> Function(String slug)>((ref) {
  return (slug) async {
    try {
      final detail = await ref.read(catalogRepositoryProvider).product(slug);
      final variant = detail.product.preferredVariant;
      if (variant == null) {
        return const BusinessRuleFailure(
          'VARIANT_UNAVAILABLE',
          'This product has no option available right now.',
        );
      }
      return await ref.read(cartViewModelProvider.notifier).add(variant.id);
    } catch (error) {
      return const ErrorMapper().map(error);
    }
  };
});
