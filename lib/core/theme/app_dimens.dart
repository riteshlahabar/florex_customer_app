import 'package:flutter/widgets.dart';

import 'app_colors.dart';

/// Spacing, radii and the handful of fixed sizes the design repeats.
///
/// The mockups are drawn on a 430px-wide phone with a 20-21px side gutter and
/// corners that stay deliberately sharp (3-7px), so these are small numbers by
/// Material's standards. That is the design, not an oversight. The type scale
/// is the exception: it is larger than the mockups (see `AppText`).
abstract final class AppDimens {
  /// The width the design is drawn at. Wider screens centre the content.
  static const phoneWidth = 430.0;

  /// Side gutter for page content.
  static const gutter = 20.0;

  /// Vertical rhythm.
  static const gapXs = 4.0;
  static const gapSm = 8.0;
  static const gapMd = 12.0;
  static const gapLg = 18.0;
  static const gapXl = 26.0;
  static const gapXxl = 34.0;

  /// Corner radii.
  static const radiusXs = 3.0;
  static const radiusSm = 4.0;
  static const radiusMd = 6.0;
  static const radiusLg = 8.0;
  static const radiusPill = 22.0;

  /// Control heights: the CSS values, with the field and search boxes grown to
  /// hold 16px input text.
  static const fieldHeight = 52.0;
  static const searchHeight = 50.0;
  static const buttonHeight = 49.0;
  static const buttonHeightSm = 43.0;
  static const bottomNavHeight = 76.0;

  /// A round icon button in the app bar.
  static const toolSize = 37.0;

  /// Space to leave under scrolling content so the bottom bar never covers it.
  static const bottomNavClearance = 94.0;

  /// A fixed height that still fits its text when the phone's text size is
  /// turned up: [fixed] (photos, padding) stays put and [text] scales.
  static double textExtent(BuildContext context, {required double fixed, required double text}) =>
      fixed + text * MediaQuery.textScalerOf(context).scale(14) / 14;

  static const cardRadius = BorderRadius.all(Radius.circular(radiusSm));
  static const panelRadius = BorderRadius.all(Radius.circular(radiusMd));

  /// The hairline every card and divider uses.
  static const hairline = BorderSide(color: AppColors.line);

  static final cardBorder = Border.all(color: AppColors.line);

  /// The soft lift under a white card on a tinted page.
  static const cardShadow = <BoxShadow>[
    BoxShadow(color: AppColors.shadowSoft, blurRadius: 16, offset: Offset(0, 5)),
  ];

  /// The deeper lift used by sheets and the phone frame itself.
  static const liftedShadow = <BoxShadow>[
    BoxShadow(color: AppColors.shadowCard, blurRadius: 25, offset: Offset(0, 10)),
  ];
}
