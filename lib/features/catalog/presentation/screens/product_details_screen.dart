import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/error_code.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/presentation/widgets/async_view.dart';
import '../../../../core/presentation/widgets/florex_app_bar.dart';
import '../../../../core/presentation/widgets/toast.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../app/presentation/router/navigation.dart';
import '../../../auth/presentation/price_access_providers.dart';
import '../../../cart/presentation/cart_view_model.dart';
import '../../../wishlist/presentation/saved_products.dart';
import '../../domain/product.dart';
import '../../domain/product_detail.dart';
import '../catalog_providers.dart';
import '../widgets/product_card_actions.dart';
import '../widgets/product_details_body.dart';

/// The product page: gallery, copy, variants, quantity, PIN check, panels,
/// reviews, questions and related flowers.
///
/// The chosen variant decides the price and what goes in the cart. Prices are
/// the server's display strings - nothing here computes a total.
class ProductDetailsScreen extends ConsumerStatefulWidget {
  const ProductDetailsScreen({required this.slug, super.key});

  final String slug;

  @override
  ConsumerState<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends ConsumerState<ProductDetailsScreen>
    with ProductCardActions {
  /// The id only: the variant itself carries a price, which a reload may
  /// change or take away.
  int? _selectedId;

  /// The quantity asked for, or null for the option's minimum.
  int? _quantity;
  bool _isAdding = false;
  bool _isBuying = false;
  bool _isSaving = false;

  /// The variant in play: the customer's choice, else the product's default
  /// (or, when that has sold out, an option still in stock).
  ProductVariant? _variantFor(Product product) =>
      product.variants.where((variant) => variant.id == _selectedId).firstOrNull ?? product.preferredVariant;

  /// What the stepper shows: always one the option is sold in.
  int _quantityOf(ProductVariant? variant) {
    if (variant == null) return 1;
    final rule = variant.quantityRule;
    return rule.fit(_quantity ?? rule.min);
  }

  void _select(Product product, ProductVariant variant) => setState(() {
        _quantity = variant.quantityRule.fit(_quantityOf(_variantFor(product)));
        _selectedId = variant.id;
      });

  Future<void> _addToCart(Product product, {required bool thenCheckout}) async {
    final variant = _variantFor(product);
    if (variant == null) {
      showToast(context, 'This product has no option available right now.');
      return;
    }

    setState(() => thenCheckout ? _isBuying = true : _isAdding = true);
    final failure = await ref.read(cartViewModelProvider.notifier).add(variant.id, quantity: _quantityOf(variant));
    if (!mounted) return;
    setState(() => thenCheckout ? _isBuying = false : _isAdding = false);

    final ok = reportOrSignIn(
      context,
      failure,
      successMessage: thenCheckout ? null : '${product.name} added to cart',
    );
    if (ok && thenCheckout) context.goTo(Routes.cart);
    if (failure case BusinessRuleFailure(code: ErrorCode.quantityNotAllowed)) {
      // The minimum or the step may have changed since the page was loaded.
      ref.invalidate(productDetailProvider(widget.slug));
    }
  }

  Future<void> _save(int productId) async {
    setState(() => _isSaving = true);
    await toggleWishlist(context, ref, productId);
    if (mounted) setState(() => _isSaving = false);
  }

  @override
  Widget build(BuildContext context) {
    final detail = ref.watch(productDetailProvider(widget.slug));

    return Scaffold(
      appBar: FlorexTitleBar(
        title: detail.value?.product.name ?? 'Product',
        // Opened from a link there is nothing to pop, so back goes to Shop.
        onBack: () => context.canPop() ? context.pop() : context.go(Routes.shop),
      ),
      body: AsyncView<ProductDetail>(
        value: detail,
        onRetry: () => ref.invalidate(productDetailProvider(widget.slug)),
        skeleton: const LoadingBlock(height: 420),
        builder: (context, data) => ProductDetailsBody(
          detail: data,
          access: ref.watch(priceAccessProvider),
          selected: _variantFor(data.product),
          quantity: _quantityOf(_variantFor(data.product)),
          isSaved: ref.watch(savedProductIdsProvider).contains(data.product.id),
          isSaving: _isSaving,
          isAdding: _isAdding,
          isBuying: _isBuying,
          onSelectVariant: (variant) => _select(data.product, variant),
          onQuantityChanged: (quantity) => setState(() => _quantity = quantity),
          onSave: () => _save(data.product.id),
          onAddToCart: () => _addToCart(data.product, thenCheckout: false),
          onBuyNow: () => _addToCart(data.product, thenCheckout: true),
        ),
      ),
    );
  }
}
