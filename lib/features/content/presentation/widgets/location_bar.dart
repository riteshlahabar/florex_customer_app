import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../delivery/presentation/delivery_providers.dart';
import '../../../delivery/presentation/widgets/pincode_check_panel.dart';

/// "DELIVERING TO Nashik, Maharashtra · CHANGE".
///
/// FLOREX delivers inside Nashik only, so that is the standing line; once the
/// customer checks a PIN the bar shows the area the server named instead.
/// CHANGE opens the PIN check.
class LocationBar extends ConsumerWidget {
  const LocationBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final checked = ref.watch(pincodeCheckViewModelProvider);
    final place = switch (checked) {
      null => 'Nashik, Maharashtra',
      final result when result.isServiceable =>
        '${result.areaName ?? 'Nashik'} · ${result.pincode}',
      final result => 'Not serviceable · ${result.pincode}',
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 0, 22, 15),
      child: Row(
        children: [
          const Icon(Icons.location_on_outlined, size: 13, color: AppColors.muted),
          const SizedBox(width: 5),
          Text('DELIVERING TO ', style: AppText.micro.copyWith(fontSize: 10)),
          Flexible(
            child: Text(
              place,
              style: AppText.caption.copyWith(
                color: AppColors.plum,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const Spacer(),
          InkWell(
            onTap: () => showPincodeSheet(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppDimens.gapXs, vertical: 2),
              child: Text(
                'CHANGE',
                style: AppText.micro.copyWith(
                  color: AppColors.berry,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
