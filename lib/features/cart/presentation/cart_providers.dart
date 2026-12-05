import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/core_providers.dart';
import '../data/cart_repository_impl.dart';
import '../domain/cart_repository.dart';

final _cartRepositoryImplProvider = Provider<CartRepositoryImpl>(
  (ref) => CartRepositoryImpl(ref.watch(apiClientProvider), ref.watch(cartTokenStoreProvider)),
);

final cartRepositoryProvider = Provider<CartRepository>((ref) => ref.watch(_cartRepositoryImplProvider));

final cartMergerProvider = Provider<CartMerger>((ref) => ref.watch(_cartRepositoryImplProvider));
