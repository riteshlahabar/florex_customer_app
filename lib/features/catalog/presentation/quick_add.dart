import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/failure.dart';
import '../../../core/presentation/async_value_x.dart';
import '../../../core/presentation/mutation.dart';
import '../../cart/domain/cart.dart';
import '../../cart/presentation/cart_view_model.dart';
import '../domain/product.dart';
import 'catalog_providers.dart';

/// Adds a product to the cart straight from a grid (the design's "ADD +").
///
/// A card knows a product, not a variant, and the cart API takes a variant -
/// so this reads the product once and adds its default variant: the smallest
/// quantity it is sold in, or one step more when it is in the cart already. A
/// product with real choices is better bought from its own page.
///
/// State: the slugs being added right now, so a second tap on the same card
/// while the first is travelling does not add it twice.
class QuickAddViewModel extends Notifier<Set<String>> {
  static const noVariant = BusinessRuleFailure('VARIANT_UNAVAILABLE', 'This product has no option available right now.');

  @override
  Set<String> build() => const {};

  /// Null on success (or when [slug] is already being added).
  Future<Failure?> add(String slug) async {
    if (state.contains(slug)) return null;
    state = {...state, slug};

    Failure? outcome;
    final failure = await runMutation(() async {
      final detail = await ref.read(catalogRepositoryProvider).product(slug);
      final variant = detail.product.preferredVariant;
      outcome = variant == null
          ? noVariant
          : await ref.read(cartViewModelProvider.notifier).add(variant.id, quantity: _quantityToAdd(variant));
    });

    if (ref.mounted) state = {...state}..remove(slug);
    return failure ?? outcome;
  }

  int _quantityToAdd(ProductVariant variant) {
    final lines = ref.read(cartViewModelProvider).currentValue?.lines ?? const <CartLine>[];
    final line = lines.where((line) => line.variantId == variant.id).firstOrNull;
    return variant.quantityRule.nextAfter(line?.quantity ?? 0);
  }
}

final quickAddViewModelProvider = NotifierProvider<QuickAddViewModel, Set<String>>(QuickAddViewModel.new);
