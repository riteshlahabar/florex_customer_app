import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/core_providers.dart';
import '../../../core/error/failure.dart';
import '../../../core/network/api_response.dart';
import '../../../core/presentation/mutation.dart';
import '../../../core/presentation/paged_notifier.dart';
import '../../auth/presentation/price_access_providers.dart';
import '../../catalog/domain/product_card.dart';
import '../data/wishlist_repository_impl.dart';
import '../domain/wishlist_repository.dart';

final wishlistRepositoryProvider = Provider<WishlistRepository>((ref) => WishlistRepositoryImpl(ref.watch(apiClientProvider)));

/// The saved-products screen. Requires a signed-in customer.
class WishlistViewModel extends PagedNotifier<ProductCard> {
  @override
  Future<PagedState<ProductCard>> build() async {
    await ref.watchPriceScope();
    return super.build();
  }

  @override
  Future<Paged<ProductCard>> fetchPage(int page) => ref.watch(wishlistRepositoryProvider).list(page: page);

  Future<Failure?> add(int productId) async {
    final failure = await runMutation(() => ref.read(wishlistRepositoryProvider).add(productId));
    if (failure == null) ref.invalidateSelf();
    return failure;
  }

  Future<Failure?> remove(int productId) async {
    final failure = await runMutation(() => ref.read(wishlistRepositoryProvider).remove(productId));
    if (failure == null) removeWhere((p) => p.id == productId);
    return failure;
  }
}

final wishlistViewModelProvider =
    AsyncNotifierProvider<WishlistViewModel, PagedState<ProductCard>>(WishlistViewModel.new);
