import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_response.dart';
import '../../../core/presentation/paged_notifier.dart';
import '../../auth/presentation/price_access_providers.dart';
import '../domain/product_card.dart';
import '../domain/product_query.dart';
import 'catalog_providers.dart';

/// The shop and category listing for one set of filters. Changing a filter
/// is a new [ProductQuery], so each combination has its own cached list.
class ProductListViewModel extends PagedNotifier<ProductCard> {
  ProductListViewModel(this.query);

  final ProductQuery query;

  @override
  Future<PagedState<ProductCard>> build() async {
    await ref.watchPriceScope();
    return super.build();
  }

  @override
  Future<Paged<ProductCard>> fetchPage(int page) => ref.watch(catalogRepositoryProvider).products(query, page: page);
}

final productListViewModelProvider =
    AsyncNotifierProvider.autoDispose.family<ProductListViewModel, PagedState<ProductCard>, ProductQuery>(
  ProductListViewModel.new,
);

/// Search results for one term (at least 2 characters, as the API requires).
class SearchViewModel extends PagedNotifier<ProductCard> {
  SearchViewModel(this.term);

  final String term;

  @override
  Future<PagedState<ProductCard>> build() async {
    await ref.watchPriceScope();
    return super.build();
  }

  @override
  Future<Paged<ProductCard>> fetchPage(int page) async {
    if (term.trim().length < 2) {
      return const Paged(items: [], meta: PageMeta(currentPage: 1, lastPage: 1, total: 0));
    }
    return ref.watch(catalogRepositoryProvider).search(term, page: page);
  }
}

final searchViewModelProvider =
    AsyncNotifierProvider.autoDispose.family<SearchViewModel, PagedState<ProductCard>, String>(SearchViewModel.new);
