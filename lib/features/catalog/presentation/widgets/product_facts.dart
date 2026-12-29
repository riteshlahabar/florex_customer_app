import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/badges.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/product.dart';

/// The labels staff put on a product, then what the flower is: its type,
/// variety and grade, as far as they are filled in.
class ProductFacts extends StatelessWidget {
  const ProductFacts({required this.product, super.key});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final facts = [
      for (final (name, value) in [
        ('Flower type', product.flowerType),
        ('Variety', product.variety),
        ('Grade', product.grade),
      ])
        if (value != null && value.trim().isNotEmpty) FactLine(name: name, value: value),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (product.labels.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 13),
            child: Wrap(
              spacing: AppDimens.gapXs,
              runSpacing: AppDimens.gapXs,
              children: [for (final label in product.labels) StatusPill(label: label.label)],
            ),
          ),
        if (facts.isNotEmpty) const SizedBox(height: 13),
        ...facts,
      ],
    );
  }
}

/// "SKU Number: FLO-ROSE-024": a name, and its value in bold.
class FactLine extends StatelessWidget {
  const FactLine({required this.name, required this.value, super.key});

  final String name;
  final String value;

  @override
  Widget build(BuildContext context) => Text.rich(
        TextSpan(
          text: '$name: ',
          style: AppText.micro,
          children: [
            TextSpan(
              text: value,
              style: AppText.micro.copyWith(color: AppColors.ink, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      );
}
