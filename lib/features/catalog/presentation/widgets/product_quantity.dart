import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/quantity_note.dart';
import '../../../../core/presentation/widgets/quantity_stepper.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/product.dart';

/// How many of the chosen option to buy: its minimum, moving by its step.
class ProductQuantity extends StatelessWidget {
  const ProductQuantity({
    required this.variant,
    required this.quantity,
    required this.onChanged,
    super.key,
  });

  final ProductVariant variant;
  final int quantity;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: AppDimens.gapLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Quantity', style: AppText.label),
            const SizedBox(height: AppDimens.gapSm),
            QuantityStepper(quantity: quantity, rule: variant.quantityRule, onChanged: onChanged),
            QuantityNote(rule: variant.quantityRule, unit: variant.unit, stemsPerPack: variant.stemsPerPack),
          ],
        ),
      );
}
