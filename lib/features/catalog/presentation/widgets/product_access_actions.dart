import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../app/presentation/router/navigation.dart';
import '../../../auth/domain/price_access.dart';

/// The product page's buttons for whoever may not buy yet: the wishlist, and
/// the way to prices in place of Add to cart and Buy now.
class ProductAccessActions extends StatelessWidget {
  const ProductAccessActions({
    required this.access,
    required this.isSaved,
    required this.isSaving,
    required this.onSave,
    super.key,
  });

  final PriceAccess access;
  final bool isSaved;
  final bool isSaving;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          SecondaryButton(
            label: isSaved ? 'Saved' : 'Add to wishlist',
            icon: isSaved ? Icons.favorite : Icons.favorite_border,
            isBusy: isSaving,
            onPressed: onSave,
            height: 43,
          ),
          const SizedBox(height: AppDimens.gapSm),
          PrimaryButton(
            label: access.isGuest ? access.priceLabel : access.actionLabel,
            onPressed: () => context.openPriceAccess(access),
            height: 43,
          ),
        ],
      );
}
