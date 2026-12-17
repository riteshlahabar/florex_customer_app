import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/section_heading.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';

/// The blush gradient band that opens the shop and category screens, with the
/// oversized flower mark bleeding off the bottom-right corner.
class ShopHero extends StatelessWidget {
  const ShopHero({
    required this.title,
    this.breadcrumb = const [],
    this.kicker,
    this.intro,
    super.key,
  });

  final String title;
  final List<String> breadcrumb;
  final String? kicker;
  final String? intro;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(gradient: AppColors.headerGradient),
        child: ClipRect(
          child: Stack(
            children: [
              const Positioned(
                right: -14,
                bottom: -46,
                child: Icon(Icons.local_florist, size: 120, color: Color(0x73E8B4C8)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(AppDimens.gapLg, 22, AppDimens.gapLg, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (breadcrumb.isNotEmpty) ...[
                      Breadcrumb(breadcrumb),
                      const SizedBox(height: 13),
                    ],
                    if (kicker case final String line)
                      Text(line.toUpperCase(), style: AppText.kicker),
                    const SizedBox(height: AppDimens.gapSm),
                    Text(title, style: AppText.h1),
                    if (intro case final String line) ...[
                      const SizedBox(height: AppDimens.gapSm),
                      SizedBox(
                        width: 290,
                        child: Text(
                          line,
                          style: AppText.bodySmall.copyWith(color: const Color(0xFF786C74)),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}
