import 'package:flutter/foundation.dart' show immutable;

import '../../../core/json/json_reader.dart';
import '../../catalog/domain/category.dart';
import '../../catalog/domain/product_card.dart';
import '../../catalog/domain/review.dart';
import 'content_models.dart';

/// One typed home-screen section, with its items already resolved by type.
///
/// Sealed: the home screen switches over the subtypes. A `type` this app
/// version does not know becomes [UnknownSection] and is skipped, so a new
/// section added in admin never breaks an older app in the store.
@immutable
sealed class HomeSection {
  const HomeSection({required this.id, this.title, this.subtitle, this.config = const {}});

  factory HomeSection.fromJson(Map<String, dynamic> json) {
    final id = json.integer('id');
    final title = json.strOrNull('title');
    final subtitle = json.strOrNull('subtitle');
    final config = json.objOrNull('config') ?? const <String, dynamic>{};

    return switch (json.strOrNull('type')) {
      'hero_slider' => HeroSliderSection(id: id, title: title, subtitle: subtitle, config: config, banners: json.list('items', Banner.fromJson)),
      'category_grid' => CategoryGridSection(id: id, title: title, subtitle: subtitle, config: config, categories: json.list('items', Category.fromJson)),
      'product_carousel' => ProductCarouselSection(id: id, title: title, subtitle: subtitle, config: config, products: json.list('items', ProductCard.fromJson)),
      'testimonials' => TestimonialsSection(id: id, title: title, subtitle: subtitle, config: config, reviews: json.list('items', Review.fromJson)),
      'faq_list' => FaqListSection(id: id, title: title, subtitle: subtitle, config: config, faqs: json.list('items', Faq.fromJson)),
      'cta_strip' || 'usp_badges' || 'rich_text' => ConfigSection(id: id, type: json.str('type'), title: title, subtitle: subtitle, config: config),
      _ => UnknownSection(id: id),
    };
  }

  final int id;
  final String? title;
  final String? subtitle;

  /// Section-specific settings from admin (CTA text and link, rich-text body,
  /// badge list...). Rich-text HTML is sanitised server-side.
  final Map<String, dynamic> config;
}

final class HeroSliderSection extends HomeSection {
  const HeroSliderSection({required super.id, required this.banners, super.title, super.subtitle, super.config});
  final List<Banner> banners;

  /// How long each slide shows before the next (`config.seconds_per_slide`,
  /// an admin setting). Null when missing or not positive: no autoplay.
  Duration? get slideInterval {
    final seconds = config['seconds_per_slide'];
    final value = seconds is num ? seconds.toInt() : int.tryParse('${seconds ?? ''}');
    return value == null || value <= 0 ? null : Duration(seconds: value);
  }
}

final class CategoryGridSection extends HomeSection {
  const CategoryGridSection({required super.id, required this.categories, super.title, super.subtitle, super.config});
  final List<Category> categories;
}

final class ProductCarouselSection extends HomeSection {
  const ProductCarouselSection({required super.id, required this.products, super.title, super.subtitle, super.config});
  final List<ProductCard> products;
}

final class TestimonialsSection extends HomeSection {
  const TestimonialsSection({required super.id, required this.reviews, super.title, super.subtitle, super.config});
  final List<Review> reviews;
}

final class FaqListSection extends HomeSection {
  const FaqListSection({required super.id, required this.faqs, super.title, super.subtitle, super.config});
  final List<Faq> faqs;
}

/// cta_strip, usp_badges and rich_text: everything they need is in [config].
final class ConfigSection extends HomeSection {
  const ConfigSection({required super.id, required this.type, super.title, super.subtitle, super.config});
  final String type;
}

final class UnknownSection extends HomeSection {
  const UnknownSection({required super.id});
}
