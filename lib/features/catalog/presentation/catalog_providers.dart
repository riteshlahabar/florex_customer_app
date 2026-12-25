import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/core_providers.dart';
import '../../auth/presentation/price_access_providers.dart';
import '../data/catalog_remote_data_source.dart';
import '../data/catalog_repository_impl.dart';
import '../domain/catalog_repository.dart';
import '../domain/category.dart';
import '../domain/product_detail.dart';
import '../domain/review_repository.dart';

final catalogRemoteDataSourceProvider =
    Provider<CatalogRemoteDataSource>((ref) => ApiCatalogRemoteDataSource(ref.watch(apiClientProvider)));

final _catalogRepositoryImplProvider =
    Provider<CatalogRepositoryImpl>((ref) => CatalogRepositoryImpl(ref.watch(catalogRemoteDataSourceProvider)));

final catalogRepositoryProvider = Provider<CatalogRepository>((ref) => ref.watch(_catalogRepositoryImplProvider));

final reviewRepositoryProvider = Provider<ReviewRepository>((ref) => ref.watch(_catalogRepositoryImplProvider));

final categoriesProvider = FutureProvider<List<Category>>((ref) => ref.watch(catalogRepositoryProvider).categories());

final coloursProvider = FutureProvider<List<Colour>>((ref) => ref.watch(catalogRepositoryProvider).colours());

/// The product page, keyed by slug and kept briefly after leaving it so
/// going back is instant. Fetched again when the customer signs in or out or is
/// approved, since it carries prices and their own review status.
final productDetailProvider = FutureProvider.autoDispose.family<ProductDetail, String>((ref, slug) async {
  final catalog = ref.watch(catalogRepositoryProvider);
  final link = ref.keepAlive();
  final timer = Future<void>.delayed(const Duration(minutes: 2), link.close);
  ref.onDispose(() => timer.ignore());
  await ref.watchPriceScope();
  return catalog.product(slug);
});

/// Every category, parents and children, flattened: what the filter chips and
/// a `?category=<slug>` deep link both need.
final categoriesFlatProvider = FutureProvider<List<Category>>((ref) async {
  final tree = await ref.watch(categoriesProvider.future);
  return [
    for (final parent in tree) ...[parent, ...parent.children],
  ];
});
