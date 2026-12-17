import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/presentation/widgets/florex_logo.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';

/// The first screen: the brand, then a way in or a way past.
///
/// Both buttons lead to the same place. There is one flow for signing in and
/// signing up (an address FLOREX has not seen becomes a new customer), so a
/// separate "create account" destination would be the same screen under a
/// different name - the mockup's two buttons are kept because the words help
/// a first-time customer, not because the paths differ.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.blushTint,
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppDimens.gutter, AppDimens.gapXl, AppDimens.gutter, AppDimens.gapXl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(child: FlorexLogo(width: 150, height: 56)),
            const SizedBox(height: AppDimens.gapXl),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('EVERY FLOWER. EVERY MARKET.', style: AppText.kicker),
                  const SizedBox(height: AppDimens.gapSm),
                  Text('Flowers for every\nmoment in Nashik.', style: AppText.h1),
                  const SizedBox(height: AppDimens.gapMd),
                  Text(
                    'Pre-book a bouquet for the date and time you want it delivered. '
                    'Sign in with your email address - no password to remember.',
                    style: AppText.bodySmall,
                  ),
                ],
              ),
            ),
            PrimaryButton(label: 'LOGIN', icon: Icons.arrow_forward, onPressed: () => context.push(Routes.signIn)),
            const SizedBox(height: AppDimens.gapMd),
            SecondaryButton(label: 'CREATE ACCOUNT', onPressed: () => context.push(Routes.signUp)),
            const SizedBox(height: AppDimens.gapSm),
            Center(
              child: LinkButton(label: 'Browse without signing in', onPressed: () => context.go(Routes.home)),
            ),
          ],
        ),
      ),
    ),
  );
}
