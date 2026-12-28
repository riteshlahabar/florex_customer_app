import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/price_access_providers.dart';
import '../domain/product_query.dart';

/// The shop screen's live filters.
///
/// Kept in a provider rather than widget state so the listing's paged
/// view-model can be keyed by the query: each combination of category, search
/// term and sort gets its own cached list, and changing one filter is a new
/// list rather than a mutation of the old one.
class ShopFilters extends Notifier<ProductQuery> {
  @override
  ProductQuery build() {
    final showsPrices = ref.watch(priceAccessProvider.select((access) => access.isOpen));
    final current = stateOrNull ?? const ProductQuery();
    if (showsPrices) return current;
    // Nothing about prices outlives the right to see them.
    return current.copyWith(
      sort: current.sort.isByPrice ? ProductSort.featured : null,
      minPaise: () => null,
      maxPaise: () => null,
    );
  }

  void setCategory(int? categoryId) => state = state.copyWith(categoryId: () => categoryId);

  void setSearch(String? term) =>
      state = state.copyWith(search: () => term == null || term.trim().isEmpty ? null : term.trim());

  void setSort(ProductSort sort) => state = state.copyWith(sort: sort);

  void toggleColour(int colourId) => state = state.copyWith(
        colourIds: state.colourIds.contains(colourId)
            ? state.colourIds.where((id) => id != colourId).toList(growable: false)
            : [...state.colourIds, colourId],
      );

  void setAvailableOnly(bool value) => state = state.copyWith(availableOnly: value);

  /// From and to, either of them open.
  void setPriceRange({int? minPaise, int? maxPaise}) =>
      state = state.copyWith(minPaise: () => minPaise, maxPaise: () => maxPaise);

  void clear() => state = const ProductQuery();

  /// True when anything but the default sort is in play - drives the
  /// "Clear" button and the filter count badge.
  bool get hasFilters =>
      state.categoryId != null ||
      state.colourIds.isNotEmpty ||
      state.availableOnly ||
      state.hasPriceRange ||
      (state.search?.isNotEmpty ?? false);
}

final shopFiltersProvider = NotifierProvider<ShopFilters, ProductQuery>(ShopFilters.new);
