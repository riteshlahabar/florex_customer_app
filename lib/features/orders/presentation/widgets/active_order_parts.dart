import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/order.dart';
import '../../domain/order_parts.dart';

/// The most recent entry of the server's timeline, in its own words.
class LatestUpdate extends StatelessWidget {
  const LatestUpdate({required this.entry, super.key});

  final TrackingEntry entry;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: AppColors.paper,
          border: Border.all(color: AppColors.line),
          borderRadius: BorderRadius.circular(AppDimens.radiusLg),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.update, size: 16, color: AppColors.berry),
            const SizedBox(width: AppDimens.gapSm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('LATEST UPDATE', style: AppText.nano.copyWith(letterSpacing: 1.1)),
                  const SizedBox(height: 3),
                  Text(entry.statusLabel, style: AppText.label.copyWith(color: AppColors.plum)),
                  if (entry.note case final String note) ...[
                    const SizedBox(height: 2),
                    Text(note, style: AppText.micro),
                  ],
                  if (entry.at case final at?) ...[
                    const SizedBox(height: 2),
                    Text(at.display, style: AppText.micro.copyWith(color: AppColors.faint)),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
}

/// A labelled fact with its icon (delivery, payment).
class OrderFact extends StatelessWidget {
  const OrderFact({required this.icon, required this.label, required this.value, this.note, super.key});

  final IconData icon;
  final String label;
  final String value;
  final String? note;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(color: AppColors.blushTint, borderRadius: BorderRadius.circular(9)),
            child: Icon(icon, size: 15, color: AppColors.plum),
          ),
          const SizedBox(width: AppDimens.gapSm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppText.nano),
                const SizedBox(height: 3),
                Text(value, style: AppText.caption.copyWith(color: AppColors.ink, fontWeight: FontWeight.w700)),
                if (note case final String line) Text(line, style: AppText.micro),
              ],
            ),
          ),
        ],
      );
}

/// "2 bundles  Red roses · Two dozen stems   ₹2,998.00".
class OrderLineRow extends StatelessWidget {
  const OrderLineRow({required this.line, super.key});

  final OrderLine line;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              constraints: const BoxConstraints(maxWidth: 92),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(color: AppColors.blush, borderRadius: BorderRadius.circular(AppDimens.radiusSm)),
              child: Text(
                line.unit.quantity(line.quantity),
                style: AppText.nano.copyWith(color: AppColors.plum, letterSpacing: 0),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: AppDimens.gapSm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(line.productName, style: AppText.caption.copyWith(color: AppColors.ink)),
                  if (line.variantName case final String variant) Text(variant, style: AppText.micro),
                ],
              ),
            ),
            const SizedBox(width: AppDimens.gapSm),
            Text(line.lineTotal.display, style: AppText.caption.copyWith(color: AppColors.ink, fontWeight: FontWeight.w700)),
          ],
        ),
      );
}
