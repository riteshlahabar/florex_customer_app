import 'package:flutter/foundation.dart';

import '../../../core/json/json_reader.dart';
import '../../../core/types/money.dart';
import '../../../core/types/quantity_rule.dart';
import '../../../core/types/sale_unit.dart';
import 'category.dart';
import 'product_card.dart';
import 'product_label.dart';
import 'stock_status.dart';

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
    this.isLowStock = false,
    this.imageUrls = const [],
    this.unit = SaleUnit.piece,
    this.quantityRule = QuantityRule.any,
    this.stemsPerPack,
  });

  factory ProductVariant.fromJson(Map<String, dynamic> json) => ProductVariant(
        id: json.integer('id'),
        name: json.str('name'),
        sku: json.str('sku'),
        price: Money.maybe(json['price']),
        mrp: Money.maybe(json['mrp']),
        discountPercent: json.intOrNull('discount_percent') ?? 0,
        isDefault: json.flag('is_default'),
        // Owner decision: a missing is_in_stock means in stock. Keep this default.
        isInStock: json.flagOr('is_in_stock', fallback: true),
        isLowStock: isLowStockIn(json),
        imageUrls: _imageUrls(json),
        unit: SaleUnit.fromJson(json),
        quantityRule: QuantityRule.fromJson(json),
        stemsPerPack: json.intOrNull('stems_per_pack'),
      );

  /// `images` in order (up to five); missing or malformed means none. An API
  /// that sends only `image` (the first photo) still gives that one.
  static List<String> _imageUrls(Map<String, dynamic> json) {
    final listed = json['images'];
    final urls = listed is List ? listed.whereType<String>().where((url) => url.isNotEmpty).toList(growable: false) : const <String>[];
    if (urls.isNotEmpty) return urls;
    final single = json.strOrNull('image');
    return single == null || single.isEmpty ? const [] : [single];
  }

  final int id;
  final String name;
  final String sku;

  /// This variant's own photos, in order; empty when it has none.
  final List<String> imageUrls;
  final Money? price;
  final Money? mrp;
  final int discountPercent;
  final bool isDefault;

  /// Missing means in stock.
  final bool isInStock;
  final bool isLowStock;

  /// What one of this variant is (bundle, kg...); missing means a piece.
  final SaleUnit unit;

  final QuantityRule quantityRule;

  /// The stems in one unit, when staff filled it in.
  final int? stemsPerPack;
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
    this.flowerType,
    this.variety,
    this.grade,
    this.labels = const [],
    this.contains = const [],
    this.images = const [],
    this.variants = const [],
    this.colours = const [],
    this.priceFrom,
    this.mrp,
    this.discountPercent = 0,
    this.isInStock = true,
    this.isLowStock = false,
  });

  factory Product.fromJson(Map<String, dynamic> json) => Product(
        id: json.integer('id'),
        name: json.str('name'),
        slug: json.str('slug'),
        sku: json.str('sku'),
        description: json.strOrNull('description'),
        careInstructions: json.strOrNull('care_instructions'),
        flowerType: json.strOrNull('flower_type'),
        variety: json.strOrNull('variety'),
        grade: json.strOrNull('grade'),
        labels: ProductLabel.listFrom(json['labels']),
        contains: (json['contains'] as List?)?.whereType<String>().toList(growable: false) ?? const [],
        images: json.list('images', ProductImage.fromJson),
        variants: json.list('variants', ProductVariant.fromJson),
        colours: json.list('colours', Colour.fromJson),
        priceFrom: Money.maybe(json['price_from']),
        mrp: Money.maybe(json['mrp']),
        discountPercent: json.intOrNull('discount_percent') ?? 0,
        rating: Rating.fromJson(json.objOrNull('rating')),
        isAvailable: json.flag('is_available'),
        // Owner decision: a missing is_in_stock means in stock. Keep this default.
        isInStock: json.flagOr('is_in_stock', fallback: true),
        isLowStock: isLowStockIn(json),
      );

  final int id;
  final String name;
  final String slug;
  final String sku;
  final String? description;
  final String? careInstructions;

  /// What the flower is, as far as staff filled it in.
  final String? flowerType;
  final String? variety;
  final String? grade;
  final List<ProductLabel> labels;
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

  /// True when no variant has plenty.
  final bool isLowStock;

  /// Whether [variant] (or, with none chosen, the product) is in stock.
  bool isInStockFor(ProductVariant? variant) => variant?.isInStock ?? isInStock;

  /// The photos to show for [variant]: its own when it has any, else the
  /// product's gallery.
  List<ProductImage> galleryFor(ProductVariant? variant) {
    final own = variant?.imageUrls ?? const <String>[];
    if (own.isEmpty) return images;
    return [for (final url in own) ProductImage(url: url, alt: '$name - ${variant!.name}')];
  }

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
