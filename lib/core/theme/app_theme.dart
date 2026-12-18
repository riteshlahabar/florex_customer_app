import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_dimens.dart';
import 'app_text_styles.dart';

/// Assembles the single [ThemeData] the app runs on.
///
/// Only Material's own widgets read this; the design-specific pieces live in
/// `core/presentation/widgets/`. There is one theme: the design has no dark
/// variant, so the app pins itself to light rather than half-supporting dark.
abstract final class AppTheme {
  static ThemeData build() {
    const scheme = ColorScheme.light(
      primary: AppColors.plum,
      onPrimary: AppColors.card,
      primaryContainer: AppColors.blush,
      onPrimaryContainer: AppColors.plum,
      secondary: AppColors.berry,
      onSecondary: AppColors.card,
      tertiary: AppColors.accent,
      onTertiary: AppColors.card,
      surface: AppColors.paper,
      onSurface: AppColors.ink,
      surfaceContainerLowest: AppColors.card,
      surfaceContainerLow: AppColors.blushTint,
      surfaceContainer: AppColors.blush,
      surfaceContainerHigh: AppColors.blushStrong,
      onSurfaceVariant: AppColors.muted,
      outline: AppColors.line,
      outlineVariant: AppColors.lineWarm,
      error: AppColors.danger,
      onError: AppColors.card,
      shadow: AppColors.plumDark,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.paper,
      fontFamily: AppFonts.text,
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,
      textTheme: _textTheme,
      appBarTheme: _appBarTheme,
      dividerTheme: const DividerThemeData(
        color: AppColors.line,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: _inputTheme,
      filledButtonTheme: _filledButtonTheme,
      outlinedButtonTheme: _outlinedButtonTheme,
      textButtonTheme: _textButtonTheme,
      iconTheme: const IconThemeData(color: AppColors.plum, size: 20),
      chipTheme: _chipTheme,
      snackBarTheme: _snackBarTheme,
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimens.radiusLg)),
        ),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: AppText.h4,
        contentTextStyle: AppText.bodySmall,
        shape: RoundedRectangleBorder(borderRadius: AppDimens.panelRadius),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.plum,
        linearTrackColor: AppColors.blush,
        strokeWidth: 2,
      ),
      sliderTheme: const SliderThemeData(
        activeTrackColor: AppColors.plum,
        inactiveTrackColor: AppColors.blushStrong,
        thumbColor: AppColors.plum,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.card : AppColors.muted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.plum : AppColors.line,
        ),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.plum : AppColors.lineWarm,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.plum : Colors.transparent,
        ),
        side: const BorderSide(color: AppColors.lineWarm, width: 1.4),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppDimens.radiusXs)),
        ),
      ),
      expansionTileTheme: const ExpansionTileThemeData(
        iconColor: AppColors.plum,
        collapsedIconColor: AppColors.muted,
        textColor: AppColors.plum,
        collapsedTextColor: AppColors.inkSoft,
        tilePadding: EdgeInsets.zero,
        childrenPadding: EdgeInsets.only(bottom: AppDimens.gapMd),
        shape: Border(bottom: AppDimens.hairline),
        collapsedShape: Border(bottom: AppDimens.hairline),
      ),
    );
  }

  static const _textTheme = TextTheme(
    displayLarge: AppText.hero,
    headlineLarge: AppText.h1,
    headlineMedium: AppText.h2,
    headlineSmall: AppText.h3,
    titleLarge: AppText.h4,
    titleMedium: AppText.h5,
    titleSmall: AppText.productName,
    bodyLarge: AppText.body,
    bodyMedium: AppText.bodySmall,
    bodySmall: AppText.caption,
    labelLarge: AppText.label,
    labelMedium: AppText.micro,
    labelSmall: AppText.nano,
  );

  static const _appBarTheme = AppBarTheme(
    backgroundColor: AppColors.paper,
    surfaceTintColor: Colors.transparent,
    foregroundColor: AppColors.plum,
    elevation: 0,
    scrolledUnderElevation: 0,
    centerTitle: false,
    titleTextStyle: AppText.h4,
    iconTheme: IconThemeData(color: AppColors.plum, size: 20),
    shape: Border(bottom: AppDimens.hairline),
  );

  static final _inputTheme = InputDecorationTheme(
    filled: true,
    fillColor: AppColors.card,
    isDense: true,
    // 15.5 above and below the 21px input line makes AppDimens.fieldHeight.
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15.5),
    // A step below the typed text, so the longer hints fit a 360px phone.
    hintStyle: AppText.bodySmall.copyWith(height: 1.3, color: AppColors.faint),
    labelStyle: AppText.label,
    floatingLabelStyle: AppText.label.copyWith(color: AppColors.plum),
    helperStyle: AppText.micro,
    helperMaxLines: 3,
    errorMaxLines: 3,
    errorStyle: AppText.micro.copyWith(color: AppColors.danger, fontWeight: FontWeight.w700),
    border: _fieldBorder(AppColors.line),
    enabledBorder: _fieldBorder(AppColors.line),
    disabledBorder: _fieldBorder(AppColors.line),
    focusedBorder: _fieldBorder(AppColors.accent, width: 1.4),
    errorBorder: _fieldBorder(AppColors.danger),
    focusedErrorBorder: _fieldBorder(AppColors.danger, width: 1.4),
  );

  static OutlineInputBorder _fieldBorder(Color color, {double width = 1}) =>
      OutlineInputBorder(
        borderRadius: AppDimens.cardRadius,
        borderSide: BorderSide(color: color, width: width),
      );

  static final _filledButtonTheme = FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: AppColors.plum,
      foregroundColor: AppColors.card,
      disabledBackgroundColor: AppColors.blushStrong,
      disabledForegroundColor: AppColors.muted,
      minimumSize: const Size.fromHeight(AppDimens.buttonHeight),
      padding: const EdgeInsets.symmetric(horizontal: AppDimens.gapMd),
      textStyle: AppText.button,
      shape: const RoundedRectangleBorder(borderRadius: AppDimens.cardRadius),
      elevation: 0,
    ),
  );

  static final _outlinedButtonTheme = OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: AppColors.plum,
      backgroundColor: AppColors.card,
      disabledForegroundColor: AppColors.faint,
      disabledBackgroundColor: AppColors.shell,
      minimumSize: const Size.fromHeight(AppDimens.buttonHeight),
      padding: const EdgeInsets.symmetric(horizontal: AppDimens.gapMd),
      textStyle: AppText.button.copyWith(color: AppColors.plum),
      shape: const RoundedRectangleBorder(borderRadius: AppDimens.cardRadius),
    ).copyWith(
      // A disabled button drops the plum outline too, so it never reads as live.
      side: WidgetStateProperty.resolveWith(
        (states) => BorderSide(
          color: states.contains(WidgetState.disabled) ? AppColors.lineWarm : AppColors.plum,
        ),
      ),
    ),
  );

  static final _textButtonTheme = TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: AppColors.plum,
      textStyle: AppText.link,
      padding: const EdgeInsets.symmetric(horizontal: AppDimens.gapSm, vertical: AppDimens.gapXs),
      minimumSize: const Size(0, 32),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
  );

  static final _chipTheme = ChipThemeData(
    backgroundColor: AppColors.card,
    selectedColor: AppColors.plum,
    side: const BorderSide(color: AppColors.lineWarm),
    labelStyle: AppText.micro.copyWith(color: const Color(0xFF765F6B), fontWeight: FontWeight.w700),
    secondaryLabelStyle: AppText.micro.copyWith(color: AppColors.card, fontWeight: FontWeight.w700),
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
    shape: const StadiumBorder(),
    showCheckmark: false,
  );

  static final _snackBarTheme = SnackBarThemeData(
    backgroundColor: AppColors.toast,
    contentTextStyle: AppText.caption.copyWith(color: AppColors.card),
    behavior: SnackBarBehavior.floating,
    elevation: 0,
    shape: const RoundedRectangleBorder(borderRadius: AppDimens.cardRadius),
    insetPadding: const EdgeInsets.fromLTRB(
      AppDimens.gutter,
      0,
      AppDimens.gutter,
      AppDimens.bottomNavClearance,
    ),
  );
}
