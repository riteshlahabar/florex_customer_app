import 'package:flutter/widgets.dart';

import 'app_colors.dart';

/// The two typefaces bundled in `assets/fonts`.
abstract final class AppFonts {
  /// Headings. Playfair Display ships at 500/600/700 only.
  static const display = 'PlayfairDisplay';

  /// Everything else. DM Sans ships at 400/500/700; a requested 600 resolves
  /// to 700, which is what the mockups' 8-9px labels look like anyway.
  static const text = 'DMSans';
}

/// The FLOREX type scale, taken straight from the mockups' CSS.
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

  /// 21px Playfair: a sub-section, a card group, a dialog title.
  static const h3 = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 21,
    height: 1.2,
    fontWeight: FontWeight.w500,
    color: AppColors.plum,
  );

  /// 17px Playfair: a category tile caption or a panel heading.
  static const h4 = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 17,
    height: 1.25,
    fontWeight: FontWeight.w500,
    color: AppColors.plum,
  );

  /// 14px Playfair: a product card's name on the listing grid.
  static const h5 = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 14,
    height: 1.3,
    fontWeight: FontWeight.w500,
    color: AppColors.plum,
  );

  /// The wide-tracked uppercase line above a heading.
  static const kicker = TextStyle(
    fontFamily: AppFonts.text,
    fontSize: 9,
    height: 1.4,
    letterSpacing: 1.98, // 0.22em
    fontWeight: FontWeight.w700,
    color: AppColors.accent,
  );

  /// A smaller kicker, used inside tinted panels and over photographs.
  static const kickerSmall = TextStyle(
    fontFamily: AppFonts.text,
    fontSize: 8,
    height: 1.4,
    letterSpacing: 1.44, // 0.18em
    fontWeight: FontWeight.w700,
    color: AppColors.berry,
  );

  /// 12px: the default reading size.
  static const body = TextStyle(
    fontFamily: AppFonts.text,
    fontSize: 12,
    height: 1.6,
    color: AppColors.ink,
  );

  /// 11px: supporting paragraphs under a heading.
  static const bodySmall = TextStyle(
    fontFamily: AppFonts.text,
    fontSize: 11,
    height: 1.6,
    color: AppColors.muted,
  );

  /// 10px: meta rows, list subtitles, helper text.
  static const caption = TextStyle(
    fontFamily: AppFonts.text,
    fontSize: 10,
    height: 1.5,
    color: AppColors.muted,
  );

  /// 9px: counts, breadcrumbs, timestamps, fine print.
  static const micro = TextStyle(
    fontFamily: AppFonts.text,
    fontSize: 9,
    height: 1.5,
    color: AppColors.muted,
  );

  /// 8px: the smallest label the design uses, always tracked.
  static const nano = TextStyle(
    fontFamily: AppFonts.text,
    fontSize: 8,
    height: 1.4,
    letterSpacing: 0.8,
    fontWeight: FontWeight.w700,
    color: AppColors.muted,
  );

  /// A product name on a card: sans, not Playfair, on the modern home grid.
  static const productName = TextStyle(
    fontFamily: AppFonts.text,
    fontSize: 10,
    height: 1.4,
    fontWeight: FontWeight.w700,
    color: AppColors.inkSoft,
  );

  /// A price. [priceLarge] is the product-detail figure.
  static const price = TextStyle(
    fontFamily: AppFonts.text,
    fontSize: 13,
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
    fontSize: 10,
    height: 1.2,
    color: AppColors.muted,
    decoration: TextDecoration.lineThrough,
  );

  /// Button text: 10px, uppercase, widely tracked.
  static const button = TextStyle(
    fontFamily: AppFonts.text,
    fontSize: 10,
    height: 1.2,
    letterSpacing: 1.5, // 0.15em
    fontWeight: FontWeight.w700,
    color: AppColors.card,
  );

  /// Button text at the size the two-up card actions use.
  static const buttonSmall = TextStyle(
    fontFamily: AppFonts.text,
    fontSize: 8,
    height: 1.2,
    letterSpacing: 0.6,
    fontWeight: FontWeight.w700,
    color: AppColors.plum,
  );

  /// A form field's label.
  static const label = TextStyle(
    fontFamily: AppFonts.text,
    fontSize: 10,
    height: 1.4,
    fontWeight: FontWeight.w700,
    color: Color(0xFF5B4C55),
  );

  /// Text typed into a field.
  static const input = TextStyle(
    fontFamily: AppFonts.text,
    fontSize: 12,
    height: 1.3,
    color: AppColors.ink,
  );

  /// A tappable inline link.
  static const link = TextStyle(
    fontFamily: AppFonts.text,
    fontSize: 10,
    height: 1.4,
    fontWeight: FontWeight.w700,
    color: AppColors.plum,
  );

  /// A bottom-navigation label.
  static const navLabel = TextStyle(
    fontFamily: AppFonts.text,
    fontSize: 9,
    height: 1.2,
    fontWeight: FontWeight.w700,
  );
}
