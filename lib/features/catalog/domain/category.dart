import 'package:flutter/foundation.dart';

import '../../../core/json/json_reader.dart';

@immutable
class Category {
  const Category({
    required this.id,
    required this.name,
    required this.slug,
    this.image,
    this.description,
    this.children = const [],
    this.productCount,
  });

  factory Category.fromJson(Map<String, dynamic> json) => Category(
        id: json.integer('id'),
        name: json.str('name'),
        slug: json.str('slug'),
        image: json.strOrNull('image'),
        description: json.strOrNull('description'),
        children: json.list('children', Category.fromJson),
        productCount: json.intOrNull('product_count'),
      );

  final int id;
  final String name;
  final String slug;
  final String? image;
  final String? description;
  final List<Category> children;
  final int? productCount;
}

@immutable
class Colour {
  const Colour({required this.id, required this.name, required this.slug, this.hex});

  factory Colour.fromJson(Map<String, dynamic> json) => Colour(
        id: json.integer('id'),
        name: json.str('name'),
        slug: json.str('slug'),
        hex: json.strOrNull('hex'),
      );

  final int id;
  final String name;
  final String slug;
  final String? hex;
}
