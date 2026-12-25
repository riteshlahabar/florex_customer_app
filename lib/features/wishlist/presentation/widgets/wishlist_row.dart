import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/presentation/widgets/price_line.dart';
import '../../../../core/presentation/widgets/remote_image.dart';
import '../../../../core/presentation/widgets/toast.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../app/presentation/router/navigation.dart';
import '../../../auth/presentation/price_access_providers.dart';
import '../../../catalog/domain/product_card.dart';
import '../../../catalog/presentation/widgets/product_card_actions.dart';
import '../../../catalog/presentation/widgets/stock_labels.dart';
import '../wishlist_view_model.dart';

/// A saved product as the design draws it: photo on the left, details on the
/// right, "ADD TO CART" and "REMOVE" along the bottom.
class WishlistRow extends ConsumerStatefulWidget {
  const WishlistRow({required this.product, super.key});

  final ProductCard product;

  @override
  ConsumerState<WishlistRow> createState() => _WishlistRowState();
}

class _WishlistRowState extends ConsumerState<WishlistRow> with ProductCardActions {
  bool _isAdding = false;
  bool _isRemoving = false;

  ProductCard get _product => widget.product;

  Future<void> _add() async {
    setState(() => _isAdding = true);
    await addToCart(context, ref, _product.slug, _product.name);
    if (mounted) setState(() => _isAdding = false);
  }

  Future<void> _remove() async {
    setState(() => _isRemoving = true);
    final failure = await ref.read(wishlistViewModelProvider.notifier).remove(_product.id);
    if (!mounted) return;
    setState(() => _isRemoving = false);
    reportMutation(context, failure, successMessage: 'Removed from your wishlist');
  }

  @override
  Widget build(BuildContext context) {
    final access = ref.watch(priceAccessProvider);
    // Sold out stays sold out; otherwise the button leads to prices.
    final leadsToPrices = !access.isOpen && _product.canBuy;

    return InkWell(
        onTap: () => context.goTo(Routes.productOf(_product.slug)),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.card,
            border: Border.all(color: const Color(0xFFF0E2E9)),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(11),
                child: SizedBox(
                  width: 112,
                  height: 118,
                  child: RemoteImage(url: _product.image, semanticLabel: _product.name),
                ),
              ),
              const SizedBox(width: AppDimens.gapMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_product.categoryName case final String category)
                      Text(
                        category.toUpperCase(),
                        style: AppText.nano.copyWith(color: AppColors.accent, letterSpacing: 0.8),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    const SizedBox(height: 5),
                    Text(
                      _product.name,
                      style: AppText.h5,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 7),
                    if (!access.isOpen)
                      Text(access.priceLabel, style: AppText.caption)
                    else if (_product.price case final price?)
                      UnitPriceText(price: price, unit: _product.unit, style: AppText.price.copyWith(color: AppColors.ink))
                    else
                      Text('Price on request', style: AppText.price.copyWith(color: AppColors.ink)),
                    const SizedBox(height: 9),
                    Row(
                      children: [
                        Expanded(
                          child: CardActionButton(
                            label: leadsToPrices ? access.actionLabel : _product.addLabel,
                            isFilled: true,
                            isBusy: _isAdding,
                            onPressed: leadsToPrices
                                ? () => context.openPriceAccess(access)
                                : (_product.canBuy ? _add : null),
                          ),
                        ),
                        const SizedBox(width: 7),
                        SizedBox(
                          width: 72,
                          child: CardActionButton(
                            label: 'Remove',
                            isBusy: _isRemoving,
                            onPressed: _remove,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
  }
}
