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
    this.minPaise,
    this.maxPaise,
  });

  final String? search;
  final ProductSort sort;
  final int? categoryId;
  final List<int> colourIds;
  final bool availableOnly;

  /// The price range, only ever set for whoever may see prices: the server
  /// ignores it otherwise.
  final int? minPaise;
  final int? maxPaise;

  bool get hasPriceRange => minPaise != null || maxPaise != null;

  /// The nullable parts are functions, so they can be cleared too.
  ProductQuery copyWith({
    String? Function()? search,
    ProductSort? sort,
    int? Function()? categoryId,
    List<int>? colourIds,
    bool? availableOnly,
    int? Function()? minPaise,
    int? Function()? maxPaise,
  }) => ProductQuery(
    search: search == null ? this.search : search(),
    sort: sort ?? this.sort,
    categoryId: categoryId == null ? this.categoryId : categoryId(),
    colourIds: colourIds ?? this.colourIds,
    availableOnly: availableOnly ?? this.availableOnly,
    minPaise: minPaise == null ? this.minPaise : minPaise(),
    maxPaise: maxPaise == null ? this.maxPaise : maxPaise(),
  );

  Map<String, dynamic> toQuery({required int page}) => {
        'page': page,
        'sort': sort.value,
        if (search != null && search!.trim().isNotEmpty) 'q': search!.trim(),
        if (categoryId != null) 'category_id': categoryId,
        if (colourIds.isNotEmpty) 'colour_ids[]': colourIds,
        if (availableOnly) 'available_only': 1,
        'min_paise': ?minPaise,
        'max_paise': ?maxPaise,
      };

  @override
  bool operator ==(Object other) =>
      other is ProductQuery &&
      other.search == search &&
      other.sort == sort &&
      other.categoryId == categoryId &&
      listEquals(other.colourIds, colourIds) &&
      other.availableOnly == availableOnly &&
      other.minPaise == minPaise &&
      other.maxPaise == maxPaise;

  @override
  int get hashCode =>
      Object.hash(search, sort, categoryId, Object.hashAll(colourIds), availableOnly, minPaise, maxPaise);
}
