import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/badges.dart';
import '../../../../core/presentation/widgets/price_line.dart';
import '../../../../core/presentation/widgets/section_heading.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../auth/domain/price_access.dart';
import '../../../delivery/presentation/widgets/pincode_check_panel.dart';
import '../../domain/product.dart';
import '../../domain/product_detail.dart';
import 'product_access_actions.dart';
import 'product_buy_actions.dart';
import 'product_facts.dart';
import 'product_gallery.dart';
import 'product_info_panels.dart';
import 'product_mini_card.dart';
import 'product_quantity.dart';
import 'product_questions.dart';
import 'product_variants.dart';
import 'stock_badge.dart';
import 'write_review_button.dart';

/// Everything on the product page under its title bar, for one chosen option.
class ProductDetailsBody extends StatelessWidget {
  const ProductDetailsBody({
    required this.detail,
    required this.access,
    required this.selected,
    required this.isSaved,
    required this.isSaving,
    required this.isAdding,
    required this.isBuying,
    required this.quantity,
    required this.onSelectVariant,
    required this.onQuantityChanged,
    required this.onSave,
    required this.onAddToCart,
    required this.onBuyNow,
    super.key,
  });

  final ProductDetail detail;
  final PriceAccess access;
  final ProductVariant? selected;

  /// How many of [selected] to add.
  final int quantity;
  final bool isSaved;
  final bool isSaving;
  final bool isAdding;
  final bool isBuying;
  final ValueChanged<ProductVariant> onSelectVariant;
  final ValueChanged<int> onQuantityChanged;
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
        ProductFacts(product: _product),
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
        if (_product.isLowStock)
          const Padding(
            padding: EdgeInsets.only(top: 10),
            child: Align(alignment: Alignment.centerLeft, child: LowStockPill()),
          ),
        ProductVariants(
          variants: _product.variants,
          selectedId: selected?.id,
          closedPriceLabel: access.isOpen ? null : access.priceLabel,
          onSelect: onSelectVariant,
        ),
        if (selected case final variant? when access.isOpen && _product.isAvailable)
          ProductQuantity(variant: variant, quantity: quantity, onChanged: onQuantityChanged),
        const SizedBox(height: AppDimens.gapLg),
        const PincodeCheckPanel(),
        const SizedBox(height: AppDimens.gapSm),
        ProductInfoPanels(product: _product),
        const SizedBox(height: 14),
        FactLine(name: 'SKU Number', value: selected?.sku ?? _product.sku),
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
          productSlug: _product.slug,
          rating: _product.rating,
          reviews: detail.reviews.items,
          approvedCount: detail.approvedReviewCount,
          action: WriteReviewButton(
            productSlug: _product.slug,
            productName: _product.name,
            reviewedLabel: WriteReviewButton.labelFor(detail.myReviewStatus),
          ),
        ),
        ProductQuestions(productSlug: _product.slug, productName: _product.name),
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

