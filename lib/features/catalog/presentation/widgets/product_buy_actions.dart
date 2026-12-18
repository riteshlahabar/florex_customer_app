import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';

/// The product page's buttons: wishlist, add to cart, and buy now with the
/// price in the label.
///
/// A product the server says is unavailable keeps only the wishlist button -
/// there is nothing to add to a cart, and offering it would only produce a
/// refusal from the server. An available product whose chosen option has sold
/// out says "Out of Stock" and keeps its buying buttons disabled.
class ProductBuyActions extends StatelessWidget {
  const ProductBuyActions({
    required this.isAvailable,
    required this.isSaved,
    this.isInStock = true,
    required this.isSaving,
    required this.isAdding,
    required this.isBuying,
    required this.buyLabel,
    required this.onSave,
    required this.onAddToCart,
    required this.onBuyNow,
    super.key,
  });

  final bool isAvailable;
  final bool isInStock;
  final bool isSaved;
  final bool isSaving;
  final bool isAdding;
  final bool isBuying;
  final String buyLabel;
  final VoidCallback onSave;
  final VoidCallback onAddToCart;
  final VoidCallback onBuyNow;

  @override
  Widget build(BuildContext context) {
    if (!isAvailable) {
      return Column(
        children: [
          SecondaryButton(
            label: isSaved ? 'Saved to wishlist' : 'Add to wishlist',
            icon: isSaved ? Icons.favorite : Icons.favorite_border,
            isBusy: isSaving,
            onPressed: onSave,
            height: 43,
          ),
          const SizedBox(height: AppDimens.gapSm),
          Text(
            'These flowers are not available to order right now.',
            style: AppText.micro.copyWith(color: AppColors.danger),
            textAlign: TextAlign.center,
          ),
        ],
      );
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: SecondaryButton(
                label: isSaved ? 'Saved' : 'Add to wishlist',
                icon: isSaved ? Icons.favorite : Icons.favorite_border,
                isBusy: isSaving,
                onPressed: onSave,
                height: 43,
              ),
            ),
            const SizedBox(width: AppDimens.gapSm),
            Expanded(
              child: SecondaryButton(
                label: 'Add to cart',
                isBusy: isAdding,
                onPressed: isInStock ? onAddToCart : null,
                height: 43,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppDimens.gapSm),
        if (isInStock)
          PrimaryButton(label: buyLabel, isBusy: isBuying, onPressed: onBuyNow, height: 43)
        else ...[
          const PrimaryButton(label: 'Out of Stock', onPressed: null, height: 43),
          const SizedBox(height: AppDimens.gapSm),
          Text(
            'This option is out of stock right now.',
            style: AppText.micro.copyWith(color: AppColors.danger),
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }
}
