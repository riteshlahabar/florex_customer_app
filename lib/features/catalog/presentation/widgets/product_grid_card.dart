import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/presentation/widgets/badges.dart';
import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/presentation/widgets/price_line.dart';
import '../../../../core/presentation/widgets/remote_image.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../app/presentation/router/navigation.dart';
import '../../../auth/presentation/price_access_providers.dart';
import '../../../wishlist/presentation/saved_products.dart';
import '../../domain/product_card.dart';
import 'product_card_actions.dart';
import 'stock_labels.dart';

/// The listing card: tag, photo, heart, centred detail, VIEW / ADD TO CART.
///
/// Used by the shop grid, search results and the wishlist, so a product looks
/// the same wherever it is found.
class ProductGridCard extends ConsumerStatefulWidget {
  const ProductGridCard({
    required this.product,
    this.trailingAction,
    super.key,
  });

  final ProductCard product;

  /// Replaces the ADD button where a screen needs its own action (the
  /// wishlist's "remove", for instance).
  final Widget? trailingAction;

  @override
  ConsumerState<ProductGridCard> createState() => _ProductGridCardState();
}

class _ProductGridCardState extends ConsumerState<ProductGridCard> with ProductCardActions {
  bool _isAdding = false;
  bool _isSaving = false;

  ProductCard get _product => widget.product;

  Future<void> _add() async {
    setState(() => _isAdding = true);
    await addToCart(context, ref, _product.slug, _product.name);
    if (mounted) setState(() => _isAdding = false);
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    await toggleWishlist(context, ref, _product.id);
    if (mounted) setState(() => _isSaving = false);
  }

  @override
  Widget build(BuildContext context) {
    final access = ref.watch(priceAccessProvider);
    final isSaved = ref.watch(savedProductIdsProvider).contains(_product.id);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(AppDimens.radiusSm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Photo(
            product: _product,
            isSaved: isSaved,
            isSaving: _isSaving,
            onSave: _save,
            onTap: () => context.goTo(Routes.productOf(_product.slug)),
          ),
          // Expanded, so the buttons sit on the bottom edge of the cell
          // when its neighbour in the row is taller.
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 10, 8, 11),
              child: Column(
                children: [
                  if (_product.categoryName case final String category)
                    Text(
                      category.toUpperCase(),
                      style: AppText.nano
                          .copyWith(color: const Color(0xFFA28E99), letterSpacing: 0),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  const SizedBox(height: 6),
                  Text(
                    _product.name,
                    style: AppText.h5,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (_product.rating.count > 0) ...[
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: RatingRow(
                        rating: _product.rating.average,
                        reviewCount: _product.rating.count,
                        starSize: 14,
                      ),
                    ),
                  ],
                  const Spacer(),
                  const SizedBox(height: 7),
                  if (!access.isOpen)
                    Text(access.priceLabel, style: AppText.micro, textAlign: TextAlign.center)
                  else if (_product.price case final price?)
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: PriceLine(price: price, compareAt: _product.mrp, unit: _product.unit),
                    )
                  else
                    Text('Price on request', style: AppText.micro),
                  const SizedBox(height: 9),
                  _Actions(
                    slug: _product.slug,
                    addLabel: _product.addLabel,
                    canBuy: _product.canBuy,
                    isAdding: _isAdding,
                    onAdd: _add,
                    trailingAction: widget.trailingAction ??
                        (access.isOpen || !_product.canBuy
                            ? null
                            : CardActionButton(
                                label: access.actionLabel,
                                isFilled: true,
                                onPressed: () => context.openPriceAccess(access),
                              )),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo({
    required this.product,
    required this.isSaved,
    required this.isSaving,
    required this.onSave,
    required this.onTap,
  });

  final ProductCard product;
  final bool isSaved;
  final bool isSaving;
  final VoidCallback onSave;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Stack(
        children: [
          GestureDetector(
            onTap: onTap,
            child: SquarePhoto(
              url: product.image,
              aspectRatio: 1 / 1.08,
              semanticLabel: product.name,
            ),
          ),
          if (product.isFeatured)
            const Positioned(left: 7, top: 8, child: TagBadge('Featured')),
          if (product.notBuyableLabel case final String label)
            Positioned(
              left: 7,
              top: 8,
              child: TagBadge(label, color: AppColors.muted),
            ),
          Positioned(
            right: 7,
            top: 7,
            child: WishHeart(
              isSaved: isSaved,
              isBusy: isSaving,
              onPressed: onSave,
              size: 27,
            ),
          ),
        ],
      );
}

class _Actions extends StatelessWidget {
  const _Actions({
    required this.slug,
    required this.addLabel,
    required this.canBuy,
    required this.isAdding,
    required this.onAdd,
    this.trailingAction,
  });

  final String slug;
  final String addLabel;
  final bool canBuy;
  final bool isAdding;
  final VoidCallback onAdd;
  final Widget? trailingAction;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          // Two to three, because ADD TO CART is the longer label.
          Expanded(
            flex: 2,
            child: CardActionButton(
              label: 'View',
              onPressed: () => context.goTo(Routes.productOf(slug)),
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            flex: 3,
            child: trailingAction ??
                CardActionButton(
                  label: addLabel,
                  isFilled: true,
                  isBusy: isAdding,
                  onPressed: canBuy ? onAdd : null,
                ),
          ),
        ],
      );
}
