import 'package:flutter/foundation.dart';

/// The listing sorts the API accepts (`ProductSort`).
enum ProductSort {
  featured('featured'),
  newest('newest'),
  nameAsc('name-asc'),
  nameDesc('name-desc'),
  priceLow('price-low'),
  priceHigh('price-high');

  const ProductSort(this.value);
  final String value;

  /// Offered only to whoever may see prices: the server ignores it otherwise.
  bool get isByPrice => this == priceLow || this == priceHigh;
}

/// Filters for `GET /products`. A value type, so it can key a provider family.
@immutable
class ProductQuery {
  const ProductQuery({
    this.search,
    this.sort = ProductSort.featured,
    this.categoryId,
    this.colourIds = const [],
    this.availableOnly = false,
  });

  final String? search;
  final ProductSort sort;
  final int? categoryId;
  final List<int> colourIds;
  final bool availableOnly;

  Map<String, dynamic> toQuery({required int page}) => {
        'page': page,
        'sort': sort.value,
        if (search != null && search!.trim().isNotEmpty) 'q': search!.trim(),
        if (categoryId != null) 'category_id': categoryId,
        if (colourIds.isNotEmpty) 'colour_ids[]': colourIds,
        if (availableOnly) 'available_only': 1,
      };

  @override
  bool operator ==(Object other) =>
      other is ProductQuery &&
      other.search == search &&
      other.sort == sort &&
      other.categoryId == categoryId &&
      listEquals(other.colourIds, colourIds) &&
      other.availableOnly == availableOnly;

  @override
  int get hashCode => Object.hash(search, sort, categoryId, Object.hashAll(colourIds), availableOnly);
}
