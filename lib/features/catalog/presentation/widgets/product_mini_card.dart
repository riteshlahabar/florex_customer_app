import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/presentation/widgets/badges.dart';
import '../../../../core/presentation/widgets/price_line.dart';
import '../../../../core/presentation/widgets/remote_image.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../app/presentation/router/navigation.dart';
import '../../../auth/domain/price_access.dart';
import '../../../auth/presentation/price_access_providers.dart';
import '../../../wishlist/presentation/saved_products.dart';
import '../../domain/product_card.dart';
import 'product_card_actions.dart';
import 'stock_labels.dart';

/// The home-screen card: square photo, heart, name, category, price and a
/// small "ADD +" - or, for whoever may not see prices, the way to them.
///
/// Tighter than [ProductGridCard] because the home grid shows it inside
/// sections rather than as the screen's whole content.
class ProductMiniCard extends ConsumerStatefulWidget {
  const ProductMiniCard({required this.product, super.key});

  final ProductCard product;

  /// The height a horizontal list must give a card [width] wide: the square
  /// photo, then a two-line name, the category and the price row.
  static double heightFor(BuildContext context, {required double width}) =>
      width + AppDimens.textExtent(context, fixed: 50, text: 74);

  @override
  ConsumerState<ProductMiniCard> createState() => _ProductMiniCardState();
}

class _ProductMiniCardState extends ConsumerState<ProductMiniCard> with ProductCardActions {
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

    return GestureDetector(
      onTap: () => context.goTo(Routes.productOf(_product.slug)),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.card,
          border: Border.all(color: AppColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              children: [
                SquarePhoto(url: _product.image, semanticLabel: _product.name),
                Positioned(
                  right: 8,
                  top: 8,
                  child: WishHeart(isSaved: isSaved, isBusy: _isSaving, onPressed: _save),
                ),
                if (_product.notBuyableLabel case final String label)
                  Positioned(
                    left: 0,
                    top: 8,
                    child: TagBadge(label, color: AppColors.muted),
                  ),
              ],
            ),
            // Expanded, so the card fills the grid cell and the price row sits
            // at the bottom whatever the cell height works out to be.
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 11),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _product.name,
                      style: AppText.productName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (_product.categoryName case final String category)
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text(
                          category,
                          style: AppText.micro.copyWith(color: const Color(0xFF9A8991)),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    const Spacer(),
                    const SizedBox(height: AppDimens.gapSm),
                    if (!access.isOpen)
                      _PriceAccessLink(access: access)
                    else
                      Row(
                        children: [
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: switch (_product.price) {
                                final price? => UnitPriceText(price: price, unit: _product.unit),
                                null => Text('—', style: AppText.price, maxLines: 1),
                              },
                            ),
                          ),
                          const SizedBox(width: 6),
                          _AddChip(
                            isBusy: _isAdding,
                            onPressed: _product.canBuy ? _add : null,
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Sign in to see prices", across the width the price and button leave free.
class _PriceAccessLink extends StatelessWidget {
  const _PriceAccessLink({required this.access});

  final PriceAccess access;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: () => context.openPriceAccess(access),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              access.priceLabel,
              style: AppText.micro.copyWith(color: AppColors.plum, fontWeight: FontWeight.w700),
              maxLines: 1,
            ),
          ),
        ),
      );
}

class _AddChip extends StatelessWidget {
  const _AddChip({required this.isBusy, required this.onPressed});

  final bool isBusy;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Material(
        color: onPressed == null ? AppColors.blushStrong : AppColors.plum,
        child: InkWell(
          onTap: isBusy ? null : onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
            child: isBusy
                ? const SizedBox(
                    width: 10,
                    height: 10,
                    child: CircularProgressIndicator(strokeWidth: 1.5, color: AppColors.card),
                  )
                : Text(
                    'ADD +',
                    style: AppText.nano.copyWith(
                      color: onPressed == null ? AppColors.muted : AppColors.card,
                      letterSpacing: 0.6,
                    ),
                  ),
          ),
        ),
      );
}
