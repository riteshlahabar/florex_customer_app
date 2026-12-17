import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';

/// The FLOREX wordmark.
///
/// Falls back to type if the asset is missing, so a broken asset never shows
/// the customer a grey box where the brand should be.
class FlorexLogo extends StatelessWidget {
  const FlorexLogo({this.width = 100, this.height = 40, super.key});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'FLOREX',
        child: Image.asset(
          'assets/images/florex-logo.webp',
          width: width,
          height: height,
          fit: BoxFit.contain,
          alignment: Alignment.centerLeft,
          excludeFromSemantics: true,
          errorBuilder: (_, _, _) => SizedBox(
            width: width,
            height: height,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'FLOREX',
                style: AppText.h4.copyWith(
                  fontSize: height * 0.45,
                  letterSpacing: 2,
                  color: AppColors.plum,
                ),
              ),
            ),
          ),
        ),
      );
}
