import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/failure.dart';
import '../../../core/network/api_response.dart';
import '../../../core/presentation/mutation.dart';
import '../../../core/presentation/paged_notifier.dart';
import '../domain/order.dart';
import 'order_providers.dart';

/// "My orders".
class OrdersListViewModel extends PagedNotifier<OrderSummary> {
  @override
  Future<Paged<OrderSummary>> fetchPage(int page) => ref.watch(orderHistoryRepositoryProvider).list(page: page);
}

final ordersListViewModelProvider =
    AsyncNotifierProvider.autoDispose<OrdersListViewModel, PagedState<OrderSummary>>(OrdersListViewModel.new);

/// One order with its status timeline, and cancelling it.
class OrderDetailViewModel extends AsyncNotifier<OrderTracking> {
  OrderDetailViewModel(this.orderNumber);

  final String orderNumber;

  @override
  Future<OrderTracking> build() => ref.watch(orderHistoryRepositoryProvider).tracking(orderNumber);

  /// Only offered when `order.isCancellable`; the server re-checks.
  Future<Failure?> cancel({String? reason}) async {
    final failure = await runMutation(() => ref.read(orderHistoryRepositoryProvider).cancel(orderNumber, reason: reason));
    if (failure == null) {
      ref.invalidateSelf();
      ref.invalidate(ordersListViewModelProvider);
    }
    return failure;
  }
}

final orderDetailViewModelProvider =
    AsyncNotifierProvider.autoDispose.family<OrderDetailViewModel, OrderTracking, String>(OrderDetailViewModel.new);
