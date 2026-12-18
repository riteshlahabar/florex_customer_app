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

  /// Offered when the order can be cancelled or a cancellation asked for; the
  /// server decides which of the two it does, and `isCancelled` reports it.
  Future<({Failure? failure, bool isCancelled})> cancel({String? reason}) async {
    Order? order;
    final failure = await runMutation(() async {
      order = await ref.read(orderHistoryRepositoryProvider).cancel(orderNumber, reason: reason);
    });
    if (!ref.mounted) return (failure: failure, isCancelled: order?.status == 'cancelled');
    if (failure == null) {
      ref.invalidateSelf();
      ref.invalidate(ordersListViewModelProvider);
    }
    return (failure: failure, isCancelled: order?.status == 'cancelled');
  }
}

final orderDetailViewModelProvider =
    AsyncNotifierProvider.autoDispose.family<OrderDetailViewModel, OrderTracking, String>(OrderDetailViewModel.new);
