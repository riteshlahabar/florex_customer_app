import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/equal_height_grid.dart';
import '../../../../core/presentation/widgets/remote_image.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/product.dart';
import 'stock_labels.dart';

/// "Choose your bouquet": the variant tiles, three to a row.
///
/// Only drawn when a product has more than one variant - a single-variant
/// product has no choice to offer.
class ProductVariants extends StatelessWidget {
  const ProductVariants({
    required this.variants,
    required this.selectedId,
    required this.onSelect,
    this.closedPriceLabel,
    this.label = 'Choose your bouquet',
    super.key,
  });

  final List<ProductVariant> variants;
  final int? selectedId;
  final ValueChanged<ProductVariant> onSelect;

  /// Stands where the prices would be for whoever may not see them.
  final String? closedPriceLabel;
  final String label;

  @override
  Widget build(BuildContext context) {
    if (variants.length < 2) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: AppDimens.gapLg, bottom: 10),
          child: Text(
            label,
            style: AppText.caption.copyWith(
              color: const Color(0xFF51424B),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        EqualHeightGrid(
          columns: 3,
          spacing: AppDimens.gapSm,
          itemCount: variants.length,
          itemBuilder: (_, i) => _VariantTile(
            variant: variants[i],
            isSelected: variants[i].id == selectedId,
            closedPriceLabel: closedPriceLabel,
            onTap: () => onSelect(variants[i]),
          ),
        ),
      ],
    );
  }
}

class _VariantTile extends StatelessWidget {
  const _VariantTile({
    required this.variant,
    required this.isSelected,
    required this.closedPriceLabel,
    required this.onTap,
  });

  final ProductVariant variant;
  final bool isSelected;
  final String? closedPriceLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFFFFF8FB) : AppColors.card,
            border: Border.all(
              color: isSelected ? AppColors.plum : AppColors.line,
              width: isSelected ? 1.5 : 1,
            ),
            borderRadius: BorderRadius.circular(5),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (variant.imageUrls.firstOrNull case final String photo) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: RemoteImage(url: photo, semanticLabel: variant.name),
                  ),
                ),
                const SizedBox(height: 4),
              ],
              Expanded(
                child: Center(
                  child: Text(
                    variant.name,
                    style: AppText.nano.copyWith(
                      color: const Color(0xFF695963),
                      letterSpacing: 0,
                      fontWeight: FontWeight.w500,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              if (closedPriceLabel case final String label when variant.isInStock)
                Text(
                  label,
                  style: AppText.micro.copyWith(color: AppColors.plum),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                )
              else
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    switch (variant.price) {
                      _ when !variant.isInStock => 'Out of Stock',
                      final price? => variant.unit.price(price),
                      null => '—',
                    },
                    style: AppText.caption.copyWith(
                      color: variant.isInStock ? AppColors.plum : AppColors.danger,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                  ),
                ),
              if (variant.isLowStock)
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    lowStockLabel,
                    style: AppText.nano.copyWith(color: AppColors.amberInk, letterSpacing: 0),
                  ),
                ),
            ],
          ),
        ),
      );
}
