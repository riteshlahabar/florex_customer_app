import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/florex_logo.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';

/// The FLOREX mark while the app finds out what to show first.
class SplashView extends StatelessWidget {
  const SplashView({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(
    backgroundColor: AppColors.blushTint,
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FlorexLogo(width: 170, height: 64),
          SizedBox(height: AppDimens.gapLg),
          SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
        ],
      ),
    ),
  );
}
