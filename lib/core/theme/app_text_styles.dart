import 'package:flutter/widgets.dart';

import 'app_colors.dart';

/// The two typefaces bundled in `assets/fonts`.
abstract final class AppFonts {
  /// Headings. Playfair Display ships at 500/600/700 only.
  static const display = 'PlayfairDisplay';

  /// Everything else. DM Sans ships at 400/500/700; a requested 600 resolves
  /// to 700, which is what the mockups' small labels look like anyway.
  static const text = 'DMSans';
}

/// The FLOREX type scale.
///
/// The families, weights and roles are the mockups'; the sizes are larger. The
/// mockups set body copy at 12px and labels at 8-10px, which the owner found far
/// too small to read on a phone, so nothing here is below 11px. Do not shrink a
/// style with `copyWith(fontSize:)` to make it fit: change the layout.
///
/// The names describe the role, not the size, so a screen never hard-codes a
/// `TextStyle`. Colour is part of the style where the design always pairs the
/// two; use `.copyWith(color:)` for the exceptions (white copy over a photo).
abstract final class AppText {
  /// 37px Playfair over the home hero photograph.
  static const hero = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 37,
    height: 1.08,
    fontWeight: FontWeight.w600,
    color: AppColors.card,
  );

  /// 31px Playfair: the title of a screen.
  static const h1 = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 31,
    height: 1.14,
    fontWeight: FontWeight.w500,
    color: AppColors.plum,
  );

  /// 26px Playfair: a section headline inside a screen.
  static const h2 = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 26,
    height: 1.15,
    fontWeight: FontWeight.w500,
    color: AppColors.plum,
  );

  /// 23px Playfair: a sub-section, a card group, a dialog title.
  static const h3 = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 23,
    height: 1.2,
    fontWeight: FontWeight.w500,
    color: AppColors.plum,
  );

  /// 20px Playfair: a panel heading or a bar title.
  static const h4 = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 20,
    height: 1.25,
    fontWeight: FontWeight.w500,
    color: AppColors.plum,
  );

  /// 17px Playfair: a product or category name on a card.
  static const h5 = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 17,
    height: 1.3,
    fontWeight: FontWeight.w500,
    color: AppColors.plum,
  );

  /// The wide-tracked uppercase line above a heading.
  static const kicker = TextStyle(
    fontFamily: AppFonts.text,
    fontSize: 12,
    height: 1.4,
    letterSpacing: 1.2, // 0.1em
    fontWeight: FontWeight.w700,
    color: AppColors.accent,
  );

  /// A smaller kicker, used inside tinted panels and over photographs.
  static const kickerSmall = TextStyle(
    fontFamily: AppFonts.text,
    fontSize: 11,
    height: 1.4,
    letterSpacing: 1, // 0.09em
    fontWeight: FontWeight.w700,
    color: AppColors.berry,
  );

  /// 15px: the default reading size.
  static const body = TextStyle(
    fontFamily: AppFonts.text,
    fontSize: 15,
    height: 1.6,
    color: AppColors.ink,
  );

  /// 14px: supporting paragraphs under a heading.
  static const bodySmall = TextStyle(
    fontFamily: AppFonts.text,
    fontSize: 14,
    height: 1.6,
    color: AppColors.muted,
  );

  /// 13px: meta rows, list subtitles, helper text.
  static const caption = TextStyle(
    fontFamily: AppFonts.text,
    fontSize: 13,
    height: 1.5,
    color: AppColors.muted,
  );

  /// 12px: counts, breadcrumbs, timestamps, fine print.
  static const micro = TextStyle(
    fontFamily: AppFonts.text,
    fontSize: 12,
    height: 1.5,
    color: AppColors.muted,
  );

  /// 11px: the smallest label the app uses, lightly tracked.
  static const nano = TextStyle(
    fontFamily: AppFonts.text,
    fontSize: 11,
    height: 1.4,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w700,
    color: AppColors.muted,
  );

  /// A product name on a card: sans, not Playfair, on the modern home grid.
  static const productName = TextStyle(
    fontFamily: AppFonts.text,
    fontSize: 14,
    height: 1.4,
    fontWeight: FontWeight.w700,
    color: AppColors.inkSoft,
  );

  /// A price. [priceLarge] is the product-detail figure.
  static const price = TextStyle(
    fontFamily: AppFonts.text,
    fontSize: 16,
    height: 1.2,
    fontWeight: FontWeight.w700,
    color: AppColors.plum,
  );

  static const priceLarge = TextStyle(
    fontFamily: AppFonts.text,
    fontSize: 22,
    height: 1.2,
    fontWeight: FontWeight.w700,
    color: AppColors.plum,
  );

  /// A struck-through compare-at price.
  static const priceStruck = TextStyle(
    fontFamily: AppFonts.text,
    fontSize: 13,
    height: 1.2,
    color: AppColors.muted,
    decoration: TextDecoration.lineThrough,
  );

  /// Button text: 14px, uppercase, lightly tracked.
  static const button = TextStyle(
    fontFamily: AppFonts.text,
    fontSize: 14,
    height: 1.2,
    letterSpacing: 0.7, // 0.05em
    fontWeight: FontWeight.w700,
    color: AppColors.card,
  );

  /// Button text at the size the two-up card actions use.
  static const buttonSmall = TextStyle(
    fontFamily: AppFonts.text,
    fontSize: 12,
    height: 1.2,
    letterSpacing: 0.2,
    fontWeight: FontWeight.w700,
    color: AppColors.plum,
  );

  /// A form field's label.
  static const label = TextStyle(
    fontFamily: AppFonts.text,
    fontSize: 14,
    height: 1.4,
    fontWeight: FontWeight.w700,
    color: Color(0xFF5B4C55),
  );

  /// Text typed into a field.
  static const input = TextStyle(
    fontFamily: AppFonts.text,
    fontSize: 16,
    height: 1.3,
    color: AppColors.ink,
  );

  /// A tappable inline link.
  static const link = TextStyle(
    fontFamily: AppFonts.text,
    fontSize: 14,
    height: 1.4,
    fontWeight: FontWeight.w700,
    color: AppColors.plum,
  );

  /// A bottom-navigation label.
  static const navLabel = TextStyle(
    fontFamily: AppFonts.text,
    fontSize: 12,
    height: 1.2,
    fontWeight: FontWeight.w700,
  );
}
