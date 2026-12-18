import 'package:flutter/foundation.dart';

import '../../../core/json/json_reader.dart';
import '../../../core/types/money.dart';
import 'category.dart';
import 'product_card.dart';

@immutable
class ProductImage {
  const ProductImage({required this.url, required this.alt});

  factory ProductImage.fromJson(Map<String, dynamic> json) =>
      ProductImage(url: json.str('url'), alt: json.strOrNull('alt') ?? '');

  final String url;
  final String alt;
}

@immutable
class ProductVariant {
  const ProductVariant({
    required this.id,
    required this.name,
    required this.sku,
    this.price,
    this.mrp,
    this.discountPercent = 0,
    this.isDefault = false,
    this.isInStock = true,
  });

  factory ProductVariant.fromJson(Map<String, dynamic> json) => ProductVariant(
        id: json.integer('id'),
        name: json.str('name'),
        sku: json.str('sku'),
        price: Money.maybe(json['price']),
        mrp: Money.maybe(json['mrp']),
        discountPercent: json.intOrNull('discount_percent') ?? 0,
        isDefault: json.flag('is_default'),
        isInStock: json.flagOr('is_in_stock', fallback: true),
      );

  final int id;
  final String name;
  final String sku;
  final Money? price;
  final Money? mrp;
  final int discountPercent;
  final bool isDefault;

  /// Missing means in stock.
  final bool isInStock;
}

/// The full product, as the product page needs it.
@immutable
class Product {
  const Product({
    required this.id,
    required this.name,
    required this.slug,
    required this.sku,
    required this.rating,
    required this.isAvailable,
    this.description,
    this.careInstructions,
    this.contains = const [],
    this.images = const [],
    this.variants = const [],
    this.colours = const [],
    this.priceFrom,
    this.mrp,
    this.discountPercent = 0,
    this.isInStock = true,
  });

  factory Product.fromJson(Map<String, dynamic> json) => Product(
        id: json.integer('id'),
        name: json.str('name'),
        slug: json.str('slug'),
        sku: json.str('sku'),
        description: json.strOrNull('description'),
        careInstructions: json.strOrNull('care_instructions'),
        contains: (json['contains'] as List?)?.whereType<String>().toList(growable: false) ?? const [],
        images: json.list('images', ProductImage.fromJson),
        variants: json.list('variants', ProductVariant.fromJson),
        colours: json.list('colours', Colour.fromJson),
        priceFrom: Money.maybe(json['price_from']),
        mrp: Money.maybe(json['mrp']),
        discountPercent: json.intOrNull('discount_percent') ?? 0,
        rating: Rating.fromJson(json.objOrNull('rating')),
        isAvailable: json.flag('is_available'),
        isInStock: json.flagOr('is_in_stock', fallback: true),
      );

  final int id;
  final String name;
  final String slug;
  final String sku;
  final String? description;
  final String? careInstructions;
  final List<String> contains;
  final List<ProductImage> images;
  final List<ProductVariant> variants;
  final List<Colour> colours;
  final Money? priceFrom;
  final Money? mrp;
  final int discountPercent;
  final Rating rating;
  final bool isAvailable;

  /// False when every active variant is sold out. Missing means in stock.
  final bool isInStock;

  /// Whether [variant] (or, with none chosen, the product) is in stock.
  bool isInStockFor(ProductVariant? variant) => variant?.isInStock ?? isInStock;

  ProductVariant? get defaultVariant =>
      variants.where((v) => v.isDefault).firstOrNull ?? variants.firstOrNull;

  /// The option to offer first: the default, unless it has sold out and
  /// another option has not.
  ProductVariant? get preferredVariant {
    final fallback = defaultVariant;
    if (fallback == null || fallback.isInStock) return fallback;
    return variants.where((v) => v.isInStock).firstOrNull ?? fallback;
  }
}
