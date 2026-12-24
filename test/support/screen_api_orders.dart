import 'package:customer_florex_app/core/network/api_response.dart';

import 'fake_adapter.dart';
import 'fixtures.dart';

/// The order list and tracking answers for `ScreenApi`, as the API sends them.

/// An order still waiting for its payment.
final unpaidOrder = {
  'order_number': 'FX10248',
  'status': 'awaiting_confirmation',
  'status_label': 'Awaiting payment',
  'total': money(298900),
  'item_count': 2,
  'payment_status': 'pending',
  'payment_status_label': 'Payment pending',
  'payment_method': 'razorpay',
  'payment_method_label': 'Online (Razorpay)',
  'is_awaiting_confirmation': true,
  'is_awaiting_payment': true,
  'is_cancellable': true,
  'can_request_cancellation': false,
  'cancellation_requested_on': null,
  'placed_on': '12-12-2026 10:30',
  'delivery_date': '24-12-2026',
  'delivery': {'date': '24-12-2026', 'slot': 'Morning (9 AM - 12 PM)'},
  'recipient': {
    'name': 'Priya Deshmukh',
    'full_address': 'Flat 12, Shanti Residency',
    'area': 'Gangapur Road',
    'city': 'Nashik',
    'district': 'Nashik',
    'state': 'Maharashtra',
    'pincode': '422013',
  },
  'coupon': {'code': 'FESTIVE20'},
  'items': [orderLine],
  'totals': orderTotals,
};

final orderLine = {
  'product_name': 'Red Roses and White Lilies Premium Bouquet',
  'variant_name': 'Two dozen stems',
  'quantity': 2,
  'unit_price': money(149900),
  'line_total': money(299800),
};

final orderTotals = {
  'subtotal': money(299800),
  'discount': money(10000),
  'delivery_charge': money(9900),
  'tax': money(4500),
  'total': money(298900),
};

/// Changes to the unpaid order once its payment is verified.
const paidOrder = {
  'status': 'confirmed',
  'status_label': 'Confirmed by FLOREX',
  'payment_status': 'paid',
  'payment_status_label': 'Paid',
  'is_awaiting_confirmation': false,
  'is_awaiting_payment': false,
};

/// An order from when FLOREX still took cash, as the history shows it.
const oldCashOrder = {
  'status_label': 'Order received - awaiting FLOREX confirmation',
  'payment_status_label': 'Pay cash on delivery',
  'payment_method': 'cod',
  'payment_method_label': 'Cash on delivery',
  'is_awaiting_payment': false,
};

/// The status history the server keeps for the order, oldest first.
final orderTimeline = [
  for (final label in ['Order placed', 'Awaiting payment'])
    {
      'status': 'placed',
      'status_label': label,
      'at': '12-12-2026 10:30',
      'note': 'Order created, awaiting payment.',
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
