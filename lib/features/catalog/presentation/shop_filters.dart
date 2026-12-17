import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/product_query.dart';

/// The shop screen's live filters.
///
/// Kept in a provider rather than widget state so the listing's paged
/// view-model can be keyed by the query: each combination of category, search
/// term and sort gets its own cached list, and changing one filter is a new
/// list rather than a mutation of the old one.
class ShopFilters extends Notifier<ProductQuery> {
  @override
  ProductQuery build() => const ProductQuery();

  void setCategory(int? categoryId) => state = ProductQuery(
        search: state.search,
        sort: state.sort,
        categoryId: categoryId,
        colourIds: state.colourIds,
        availableOnly: state.availableOnly,
      );

  void setSearch(String? term) => state = ProductQuery(
        search: term == null || term.trim().isEmpty ? null : term.trim(),
        sort: state.sort,
        categoryId: state.categoryId,
        colourIds: state.colourIds,
        availableOnly: state.availableOnly,
      );

  void setSort(ProductSort sort) => state = ProductQuery(
        search: state.search,
        sort: sort,
        categoryId: state.categoryId,
        colourIds: state.colourIds,
        availableOnly: state.availableOnly,
      );

  void toggleColour(int colourId) {
    final colours = state.colourIds.contains(colourId)
        ? state.colourIds.where((id) => id != colourId).toList(growable: false)
        : [...state.colourIds, colourId];
    state = ProductQuery(
      search: state.search,
      sort: state.sort,
      categoryId: state.categoryId,
      colourIds: colours,
      availableOnly: state.availableOnly,
    );
  }

  void setAvailableOnly(bool value) => state = ProductQuery(
        search: state.search,
        sort: state.sort,
        categoryId: state.categoryId,
        colourIds: state.colourIds,
        availableOnly: value,
      );

  void clear() => state = const ProductQuery();

  /// True when anything but the default sort is in play - drives the
  /// "Clear" button and the filter count badge.
  bool get hasFilters =>
      state.categoryId != null ||
      state.colourIds.isNotEmpty ||
      state.availableOnly ||
      (state.search?.isNotEmpty ?? false);
}

final shopFiltersProvider = NotifierProvider<ShopFilters, ProductQuery>(ShopFilters.new);
