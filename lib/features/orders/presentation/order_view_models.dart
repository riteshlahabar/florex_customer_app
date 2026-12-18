import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/failure.dart';
import '../../../core/network/api_response.dart';
import '../../../core/presentation/mutation.dart';
import '../../../core/presentation/paged_notifier.dart';
import '../../auth/presentation/session_view_model.dart';
import '../domain/order.dart';
import 'current_orders_view_model.dart';
import 'order_providers.dart';

/// The order-history search box: what the customer typed, settled.
///
/// Keystrokes are debounced here so a fast typist sends one `?q=` request,
/// not one per letter. The state is the term the list is searching for.
class OrderSearchViewModel extends Notifier<String> {
  static const debounce = Duration(milliseconds: 400);

  /// The server refuses longer terms; no order number is this long.
  static const maxLength = 30;

  Timer? _timer;

  @override
  String build() {
    ref.watch(sessionKeyProvider);
    ref.onDispose(() => _timer?.cancel());
    return '';
  }

  void search(String text) {
    _timer?.cancel();
    final trimmed = text.trim();
    final term = trimmed.length > maxLength ? trimmed.substring(0, maxLength) : trimmed;
    _timer = Timer(debounce, () {
      if (ref.mounted && term != state) state = term;
    });
  }
}

final orderSearchViewModelProvider =
    NotifierProvider.autoDispose<OrderSearchViewModel, String>(OrderSearchViewModel.new);

/// "Order history": every order, newest first, or those matching the search
/// term. The search runs on the server, so it finds an order on any page.
class OrdersListViewModel extends PagedNotifier<OrderSummary> {
  String _term = '';

  @override
  Future<PagedState<OrderSummary>> build() {
    ref.watch(sessionKeyProvider);
    ref.watch(orderHistoryRepositoryProvider);
    _term = ref.watch(orderSearchViewModelProvider);
    return super.build();
  }

  @override
  Future<Paged<OrderSummary>> fetchPage(int page) =>
      ref.read(orderHistoryRepositoryProvider).list(page: page, search: _term.isEmpty ? null : _term);
}

final ordersListViewModelProvider =
    AsyncNotifierProvider.autoDispose<OrdersListViewModel, PagedState<OrderSummary>>(OrdersListViewModel.new);

/// One order with its status timeline, and cancelling it.
class OrderDetailViewModel extends AsyncNotifier<OrderTracking> {
  OrderDetailViewModel(this.orderNumber);

  final String orderNumber;

  @override
  Future<OrderTracking> build() {
    ref.watch(sessionKeyProvider);
    return ref.watch(orderHistoryRepositoryProvider).tracking(orderNumber);
  }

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
      ref.invalidate(currentOrdersViewModelProvider);
    }
    return (failure: failure, isCancelled: order?.status == 'cancelled');
  }
}

final orderDetailViewModelProvider =
    AsyncNotifierProvider.autoDispose.family<OrderDetailViewModel, OrderTracking, String>(OrderDetailViewModel.new);
