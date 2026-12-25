import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/presentation/widgets/async_view.dart';
import '../../../../core/presentation/widgets/badges.dart';
import '../../../../core/presentation/widgets/florex_app_bar.dart';
import '../../../../core/presentation/widgets/price_line.dart';
import '../../../../core/presentation/widgets/section_heading.dart';
import '../../../../core/presentation/widgets/toast.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../app/presentation/router/navigation.dart';
import '../../../auth/domain/price_access.dart';
import '../../../auth/presentation/price_access_providers.dart';
import '../../../cart/presentation/cart_view_model.dart';
import '../../../delivery/presentation/widgets/pincode_check_panel.dart';
import '../../../wishlist/presentation/saved_products.dart';
import '../../domain/product.dart';
import '../../domain/product_detail.dart';
import '../catalog_providers.dart';
import '../widgets/product_access_actions.dart';
import '../widgets/product_buy_actions.dart';
import '../widgets/product_card_actions.dart';
import '../widgets/product_gallery.dart';
import '../widgets/product_info_panels.dart';
import '../widgets/product_mini_card.dart';
import '../widgets/product_variants.dart';
import '../widgets/write_review_button.dart';

/// The product page: gallery, copy, variants, PIN check, panels, reviews and
/// related flowers.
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
  bool _isAdding = false;
  bool _isBuying = false;
  bool _isSaving = false;

  /// The variant in play: the customer's choice, else the product's default
  /// (or, when that has sold out, an option still in stock).
  ProductVariant? _variantFor(Product product) =>
      product.variants.where((variant) => variant.id == _selectedId).firstOrNull ?? product.preferredVariant;

  Future<void> _addToCart(Product product, {required bool thenCheckout}) async {
    final variant = _variantFor(product);
    if (variant == null) {
      showToast(context, 'This product has no option available right now.');
      return;
    }

    setState(() => thenCheckout ? _isBuying = true : _isAdding = true);
    final failure = await ref.read(cartViewModelProvider.notifier).add(variant.id);
    if (!mounted) return;
    setState(() => thenCheckout ? _isBuying = false : _isAdding = false);

    final ok = reportOrSignIn(
      context,
      failure,
      successMessage: thenCheckout ? null : '${product.name} added to cart',
    );
    if (ok && thenCheckout) context.goTo(Routes.cart);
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
        builder: (context, data) => _Body(
          detail: data,
          access: ref.watch(priceAccessProvider),
          selected: _variantFor(data.product),
          isSaved: ref.watch(savedProductIdsProvider).contains(data.product.id),
          isSaving: _isSaving,
          isAdding: _isAdding,
          isBuying: _isBuying,
          onSelectVariant: (variant) => setState(() => _selectedId = variant.id),
          onSave: () => _save(data.product.id),
          onAddToCart: () => _addToCart(data.product, thenCheckout: false),
          onBuyNow: () => _addToCart(data.product, thenCheckout: true),
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.detail,
    required this.access,
    required this.selected,
    required this.isSaved,
    required this.isSaving,
    required this.isAdding,
    required this.isBuying,
    required this.onSelectVariant,
    required this.onSave,
    required this.onAddToCart,
    required this.onBuyNow,
  });

  final ProductDetail detail;
  final PriceAccess access;
  final ProductVariant? selected;
  final bool isSaved;
  final bool isSaving;
  final bool isAdding;
  final bool isBuying;
  final ValueChanged<ProductVariant> onSelectVariant;
  final VoidCallback onSave;
  final VoidCallback onAddToCart;
  final VoidCallback onBuyNow;

  Product get _product => detail.product;

  @override
  Widget build(BuildContext context) {
    final price = access.isOpen ? selected?.price ?? _product.priceFrom : null;
    final mrp = selected?.mrp ?? _product.mrp;
    final discount = access.isOpen ? selected?.discountPercent ?? _product.discountPercent : 0;
    final unit = (selected ?? _product.defaultVariant)?.unit;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 15, 16, AppDimens.gapXxl),
      children: [
        Breadcrumb(['Home', 'Shop', _product.name]),
        const SizedBox(height: 13),
        ProductGallery(
          // A new variant starts its gallery from the first photo.
          key: ValueKey(selected?.id),
          images: _product.galleryFor(selected),
          name: _product.name,
          tag: discount > 0 ? '$discount% off' : null,
        ),
        const SizedBox(height: 20),
        if (_product.colours.isNotEmpty)
          Text(
            _product.colours.map((c) => c.name).join(' · ').toUpperCase(),
            style: AppText.kickerSmall.copyWith(color: AppColors.accent, letterSpacing: 1),
          ),
        const SizedBox(height: AppDimens.gapSm),
        Text(_product.name, style: AppText.h2.copyWith(fontSize: 27)),
        if (_product.rating.count > 0) ...[
          const SizedBox(height: AppDimens.gapSm),
          RatingRow(
            rating: _product.rating.average,
            ratingCount: _product.rating.count,
            reviewCount: detail.approvedReviewCount,
          ),
        ],
        const SizedBox(height: 13),
        if (price != null)
          PriceLine(
            price: price,
            compareAt: mrp,
            discountLabel: discount > 0 ? '$discount% OFF' : null,
            priceStyle: AppText.priceLarge,
            unit: unit,
          )
        else
          Text(access.isOpen ? 'Price on request' : access.priceLabel, style: AppText.bodySmall),
        ProductVariants(
          variants: _product.variants,
          selectedId: selected?.id,
          closedPriceLabel: access.isOpen ? null : access.priceLabel,
          onSelect: onSelectVariant,
        ),
        const SizedBox(height: AppDimens.gapLg),
        const PincodeCheckPanel(),
        const SizedBox(height: AppDimens.gapSm),
        ProductInfoPanels(product: _product),
        const SizedBox(height: 14),
        Text.rich(
          TextSpan(
            text: 'SKU Number: ',
            style: AppText.micro,
            children: [
              TextSpan(
                text: selected?.sku ?? _product.sku,
                style: AppText.micro.copyWith(color: AppColors.ink, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        const SizedBox(height: 13),
        const OfferStrip(
          message: 'Offers available — any coupon you hold can be applied in the cart.',
        ),
        const SizedBox(height: 13),
        Text(
          'Earliest delivery: schedule your preferred future date and time slot at checkout.',
          style: AppText.micro,
        ),
        const SizedBox(height: AppDimens.gapMd),
        if (_product.isAvailable && !access.isOpen)
          ProductAccessActions(access: access, isSaved: isSaved, isSaving: isSaving, onSave: onSave)
        else
          ProductBuyActions(
            isAvailable: _product.isAvailable,
            isInStock: _product.isInStockFor(selected),
            isSaved: isSaved,
            isSaving: isSaving,
            isAdding: isAdding,
            isBuying: isBuying,
            buyLabel: price == null ? 'Buy now' : 'Buy now · ${price.display}',
            onSave: onSave,
            onAddToCart: onAddToCart,
            onBuyNow: onBuyNow,
          ),
        ProductReviews(
          rating: _product.rating,
          reviews: detail.reviews.items,
          approvedCount: detail.approvedReviewCount,
          action: WriteReviewButton(
            productSlug: _product.slug,
            productName: _product.name,
            reviewedLabel: WriteReviewButton.labelFor(detail.myReviewStatus),
          ),
        ),
        if (detail.related.isNotEmpty) ...[
          const SizedBox(height: AppDimens.gapXl),
          SectionHeading(title: 'You may also like', style: AppText.h3),
          const SizedBox(height: 13),
          SizedBox(
            height: ProductMiniCard.heightFor(context, width: 170),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.zero,
              itemCount: detail.related.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppDimens.gapMd),
              itemBuilder: (_, i) => SizedBox(
                width: 170,
                child: ProductMiniCard(product: detail.related[i]),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

