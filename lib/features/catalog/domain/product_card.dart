import 'package:flutter/foundation.dart';

import '../../../core/json/json_reader.dart';
import '../../../core/types/money.dart';
import '../../../core/types/sale_unit.dart';
import 'stock_status.dart';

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
    this.isInStock = true,
    this.isLowStock = false,
    this.unit = SaleUnit.piece,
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
        // Missing means in stock: an older API does not send it.
        isInStock: json.flagOr('is_in_stock', fallback: true),
        isLowStock: isLowStockIn(json),
        unit: SaleUnit.from([json, json.objOrNull('variant')]),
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

  /// False when every active variant is sold out: still listed, not buyable.
  final bool isInStock;
  final bool isLowStock;

  /// The unit [price] is for; missing means a piece.
  final SaleUnit unit;

  /// Something can be added to a cart: available and in stock.
  bool get canBuy => isAvailable && isInStock;
}
