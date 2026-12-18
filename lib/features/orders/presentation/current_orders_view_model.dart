import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/session_view_model.dart';
import '../domain/order.dart';
import '../domain/order_repository.dart';
import 'order_providers.dart';

/// "My order": the customer's orders still on their way.
///
/// One `GET /orders?status=active` call: the server decides which statuses
/// are active, and each entry carries its items and timeline, so no
/// per-order tracking call is made.
class CurrentOrdersViewModel extends AsyncNotifier<List<OrderSummary>> {
  /// The server's largest page; nobody has more flowers than this on the way.
  static const pageSize = 60;

  @override
  Future<List<OrderSummary>> build() async {
    ref.watch(sessionKeyProvider);
    final active = await ref
        .watch(orderHistoryRepositoryProvider)
        .list(perPage: pageSize, scope: OrderListScope.active);
    return active.items;
  }
}

final currentOrdersViewModelProvider =
    AsyncNotifierProvider.autoDispose<CurrentOrdersViewModel, List<OrderSummary>>(CurrentOrdersViewModel.new);
