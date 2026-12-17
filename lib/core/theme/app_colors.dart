import 'package:flutter/material.dart';

/// Every colour in the FLOREX design, named once.
///
/// The values come from the mockups in `Florex Mobile App Design/`. The
/// "Modern" home screen is the reference set (plum / berry / blush on paper);
/// the older screens' wine and pink map onto [plum] and [accent].
///
/// Widgets read these through `Theme.of(context)` where Material supports it
/// and through `AppColors` directly for the design-specific shades Material
/// has no slot for (blush panels, the amber offer card, the toast).
abstract final class AppColors {
  /// Brand colour: headings, primary buttons, active navigation.
  static const plum = Color(0xFF650B3D);

  /// Pressed/overlay shade of [plum], and the colour every shadow is tinted with.
  static const plumDark = Color(0xFF4B092E);

  /// Secondary brand tone: links, "VIEW ALL" actions, small captions.
  static const berry = Color(0xFF8E245B);

  /// The eyebrow/kicker pink that runs above most headings.
  static const accent = Color(0xFFD83E82);

  /// Decorative flower marks and dividers on tinted panels.
  static const rose = Color(0xFFE8A9BF);

  /// Serviceability and success states.
  static const green = Color(0xFF579A37);

  /// Ratings stars and the offer card's text.
  static const amber = Color(0xFFC28C2F);
  static const amberInk = Color(0xFFA47B23);
  static const amberSurface = Color(0xFFFFF7E9);
  static const amberLine = Color(0xFFF3E4C5);

  /// Page background inside the phone frame.
  static const paper = Color(0xFFFFFAFB);

  /// Pure white cards sitting on [paper] or on a tinted section.
  static const card = Color(0xFFFFFFFF);

  /// The neutral behind the phone frame on a wide screen.
  static const shell = Color(0xFFEEE9EB);

  /// Body text.
  static const ink = Color(0xFF30242A);

  /// Product names and form labels: softer than [ink], darker than [muted].
  static const inkSoft = Color(0xFF493640);

  /// Supporting copy, meta lines, inactive navigation labels.
  static const muted = Color(0xFF8B7B82);

  /// The lightest readable grey, used for terms and fine print.
  static const faint = Color(0xFFA59AA1);

  /// Hairlines: card borders, dividers, input outlines.
  static const line = Color(0xFFEEE3E7);

  /// A slightly warmer hairline for inputs and chips.
  static const lineWarm = Color(0xFFEADDE2);

  /// Tinted blush panels, lightest to strongest.
  static const blushTint = Color(0xFFFBF0F4);
  static const blush = Color(0xFFF8EDF1);
  static const blushStrong = Color(0xFFF0DCE4);

  /// Behind the active bottom-navigation icon.
  static const navActive = Color(0xFFF7E8EE);

  /// Image placeholder while a photo loads or when one is missing.
  static const imagePlaceholder = Color(0xFFE9D9DF);

  /// Snack bars / toasts.
  static const toast = Color(0xFF321B28);

  /// The inline notice strip on forms.
  static const noticeSurface = Color(0xFFFFF1F5);
  static const noticeInk = Color(0xFF8A174E);

  /// Required-field asterisks and validation messages.
  static const danger = Color(0xFFC0203F);

  /// Shadow colours, already carrying their opacity.
  static const shadowSoft = Color(0x0D53102F);
  static const shadowCard = Color(0x14650B3D);
  static const shadowLifted = Color(0x244B092E);

  /// Gradient used by the login/listing headers.
  static const headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFF7FA), Color(0xFFF6E8EE)],
  );

  /// The dark wash that lets white copy sit over a photograph.
  ///
  /// Reaches further up the image than the mockup's CSS: a pale flower
  /// photograph left the kicker above the headline unreadable on a phone.
  static const photoScrim = LinearGradient(
    begin: Alignment.bottomCenter,
    end: Alignment.topCenter,
    colors: [Color(0xCC2B0C1D), Color(0x662B0C1D), Color(0x002B0C1D)],
    stops: [0.0, 0.5, 0.85],
  );
}
