import 'package:customer_florex_app/core/network/api_response.dart';

import 'fixtures.dart';

/// The order list and tracking answers for `ScreenApi`, as the API sends them.

/// The status history the server keeps for the cash order, oldest first.
final orderTimeline = [
  for (final label in ['Order placed', 'Awaiting confirmation'])
    {
      'status': 'placed',
      'status_label': label,
      'at': '12-12-2026 10:30',
      'note': 'Cash on delivery order placed, awaiting FLOREX approval.',
    },
];

const _closed = {'delivered', 'cancelled', 'rejected', 'expired'};

/// `GET /orders`: honours `status=active|past` and the `q` order-number search,
/// and each entry carries its items, slot and timeline like the real list.
ApiResponse orderListAnswer(Map<String, dynamic> order, Map<String, dynamic>? query, Map<String, dynamic> page) {
  final isActive = !_closed.contains(order['status']);
  final status = query?['status'];
  final term = (query?['q'] as String?)?.toUpperCase();
  final matches = (status != 'active' || isActive) &&
      (status != 'past' || !isActive) &&
      (term == null || (order['order_number'] as String).contains(term));
  if (!matches) return ok(const <Object>[], const {'current_page': 1, 'last_page': 1, 'per_page': 20, 'total': 0});

  final delivery = order['delivery'] as Map<String, dynamic>? ?? const {};
  return ok([
    {
      ...order,
      'is_active': isActive,
      'delivery_slot_label': delivery['slot'],
      'timeline': orderTimeline,
      'latest_update': orderTimeline.last,
    },
  ], page);
}
