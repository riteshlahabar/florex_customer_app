import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/badges.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/product_card.dart';
import 'stock_labels.dart';

/// The stock label on a card's photo: "Out of Stock", "Sold out" or "Low
/// stock", and nothing when there is plenty.
class StockBadge extends StatelessWidget {
  const StockBadge(this.product, {super.key});

  final ProductCard product;

  @override
  Widget build(BuildContext context) => switch (product.stockLabel) {
        final label? => TagBadge(
            label,
            color: product.notBuyableLabel == null ? AppColors.amberInk : AppColors.muted,
          ),
        null => const SizedBox.shrink(),
      };
}

/// "Low stock" on the product page.
class LowStockPill extends StatelessWidget {
  const LowStockPill({super.key});

  @override
  Widget build(BuildContext context) => const StatusPill(
        label: lowStockLabel,
        foreground: AppColors.amberInk,
        background: AppColors.amberSurface,
      );
}
