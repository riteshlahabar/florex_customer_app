import 'package:flutter/foundation.dart';

import '../../../core/json/json_reader.dart';
import '../../../core/types/money.dart';

@immutable
class Rating {
  const Rating({required this.average, required this.count});

  factory Rating.fromJson(Map<String, dynamic>? json) => Rating(
        average: (json?['average'] as num?)?.toDouble() ?? 0,
        count: (json?['count'] as num?)?.toInt() ?? 0,
      );

  final double average;
  final int count;
}

/// A product in a list or carousel.
@immutable
class ProductCard {
  const ProductCard({
    required this.id,
    required this.name,
    required this.slug,
    required this.rating,
    required this.isAvailable,
    this.image,
    this.categoryName,
    this.price,
    this.mrp,
    this.discountPercent = 0,
    this.isFeatured = false,
  });

  factory ProductCard.fromJson(Map<String, dynamic> json) => ProductCard(
        id: json.integer('id'),
        name: json.str('name'),
        slug: json.str('slug'),
        image: json.strOrNull('image'),
        categoryName: json.objOrNull('category')?.strOrNull('name'),
        price: Money.maybe(json['price']),
        mrp: Money.maybe(json['mrp']),
        discountPercent: json.intOrNull('discount_percent') ?? 0,
        rating: Rating.fromJson(json.objOrNull('rating')),
        isFeatured: json.flag('is_featured'),
        isAvailable: json.flag('is_available'),
      );

  final int id;
  final String name;
  final String slug;
  final String? image;
  final String? categoryName;
  final Money? price;
  final Money? mrp;
  final int discountPercent;
  final Rating rating;
  final bool isFeatured;
  final bool isAvailable;
}
