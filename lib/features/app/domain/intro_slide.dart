import 'package:flutter/foundation.dart' show immutable;

/// One introductory screen, worded by the admin (`app.intro_*` settings).
@immutable
class IntroSlide {
  const IntroSlide({required this.title, this.text, this.imageUrl});

  /// How many the admin can fill in.
  static const maximum = 3;

  /// The slides [settings] hold, in order: none when they are switched off, and
  /// one without a title is left out.
  static List<IntroSlide> fromSettings(Map<String, dynamic> settings) {
    String? read(String key) {
      final value = settings['app.$key'];
      return value is String && value.trim().isNotEmpty ? value.trim() : null;
    }

    if (read('intro_enabled') != '1') return const [];
    return [
      for (var number = 1; number <= maximum; number++)
        if (read('intro_${number}_title') case final title?)
          IntroSlide(title: title, text: read('intro_${number}_text'), imageUrl: read('intro_${number}_image')),
    ];
  }

  final String title;
  final String? text;
  final String? imageUrl;
}
