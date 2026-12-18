import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';

/// "Set as default address": the blush checkbox row on the address form.
///
/// The default address is the one checkout offers first, so this is the only
/// place a customer chooses it while adding an address.
class DefaultAddressToggle extends StatelessWidget {
  const DefaultAddressToggle({required this.value, required this.onChanged, super.key});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: () => onChanged(!value),
        child: Container(
          margin: const EdgeInsets.only(top: 5, bottom: 14),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF8FB),
            borderRadius: BorderRadius.circular(AppDimens.radiusSm),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 18,
                height: 18,
                child: Checkbox(
                  value: value,
                  onChanged: (next) => onChanged(next ?? false),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
              const SizedBox(width: AppDimens.gapSm),
              Expanded(
                child: Text(
                  'Set as default address',
                  style: AppText.caption.copyWith(color: AppColors.plum),
                ),
              ),
            ],
          ),
        ),
      );
}
