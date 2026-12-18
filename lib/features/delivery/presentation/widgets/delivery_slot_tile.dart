import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/delivery_models.dart';

/// One delivery window on the schedule step.
///
/// The chosen window is unmistakable: a filled tint, a heavier plum border and
/// a check mark, not a thin outline alone. A full window is faded, struck
/// through and not tappable.
class DeliverySlotTile extends StatelessWidget {
  const DeliverySlotTile({required this.slot, required this.isSelected, required this.onTap, super.key});

  final DeliverySlot slot;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: isSelected,
        enabled: slot.isAvailable,
        child: Opacity(
          opacity: slot.isAvailable ? 1 : 0.38,
          child: GestureDetector(
            onTap: slot.isAvailable ? onTap : null,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.blushStrong : AppColors.card,
                border: Border.all(
                  color: isSelected ? AppColors.plum : const Color(0xFFF0E4EA),
                  width: isSelected ? 2 : 1,
                ),
                borderRadius: BorderRadius.circular(AppDimens.radiusSm),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (isSelected)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 4),
                      child: Icon(Icons.check_circle, size: 18, color: AppColors.plum),
                    ),
                  Text(
                    slot.label,
                    textAlign: TextAlign.center,
                    style: AppText.caption.copyWith(
                      color: AppColors.plum,
                      fontWeight: FontWeight.w700,
                      decoration: slot.isAvailable ? null : TextDecoration.lineThrough,
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isSelected ? 'Selected' : (slot.isAvailable ? '${slot.remaining} left' : 'Full'),
                    style: isSelected
                        ? AppText.micro.copyWith(color: AppColors.plum, fontWeight: FontWeight.w700)
                        : AppText.micro,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}
