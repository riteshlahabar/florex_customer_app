import 'package:customer_florex_app/core/network/api_response.dart';

import 'fake_adapter.dart';

Map<String, dynamic> cartJson({int itemCount = 1, int totalPaise = 49900}) => {
      'items': [
        {
          'id': 7,
          'quantity': itemCount,
          // `variant` and `product` are siblings on a cart item, as the API
          // sends them - verified against a running server.
          'variant': {'id': 3, 'name': '12 stems', 'sku': 'FLO-ROSE-012'},
          'product': {'id': 5, 'name': 'Red Roses', 'slug': 'red-roses', 'image': null},
          'unit_price': money(49900),
          'current_unit_price': money(49900),
          'price_changed': false,
          'line_total': money(49900 * itemCount),
          'is_available': true,
        },
      ],
      'coupon': null,
      'totals': {
        'subtotal': money(totalPaise),
        'discount': money(0),
        'delivery_charge': money(0),
        'tax': money(0),
        'total': money(totalPaise),
        'item_count': itemCount,
      },
      'has_unavailable_items': false,
    };

/// A customer FLOREX has approved, as `UserResource` sends one.
Map<String, dynamic> userJson() => {
      'id': 1,
      'name': 'Asha',
      'email': 'asha@example.com',
      'phone': '9876543210',
      'customer_type': 'individual',
      'business_name': null,
      'gstin': null,
      'approval_status': 'approved',
      'approval_message': 'Your account is approved.',
      'approval_note': null,
    };

/// The same customer, not approved: what differs in each status.
Map<String, dynamic> closedUserJson(String status, {String? note}) => {
      ...userJson(),
      'approval_status': status,
      'approval_message': 'Server message for $status.',
      'approval_note': note,
    };

/// No longer offered; a server that still lists it is ignored.
const codJson = {'value': 'cod', 'label': 'Cash on delivery'};
const razorpayJson = {'value': 'razorpay', 'label': 'Online (Razorpay)'};

Map<String, dynamic> quoteJson(
  int expectedTotalPaise, {
  List<Map<String, String>> methods = const [razorpayJson],
  bool isTestMode = false,
}) =>
    {
      'items': [],
      'subtotal': money(expectedTotalPaise),
      'discount': money(0),
      'delivery_charge': money(0),
      'tax': money(0),
      'total': money(expectedTotalPaise),
      'expected_total_paise': expectedTotalPaise,
      'payment_methods': methods,
      'payment_test_mode': isTestMode,
    };

/// The `payment` block of a placed order, as the API sends it.
const paymentJson = <String, dynamic>{
  'required': true,
  'test_mode': false,
  'gateway': 'razorpay',
  'key_id': 'rzp_test_abc',
  'razorpay_order_id': 'order_abc',
  'amount_paise': 298900,
  'currency': 'INR',
  'order_number': 'FX10248',
  'name': 'FLOREX',
  'prefill': {'name': 'Asha', 'email': 'asha@example.com', 'contact': '+919822001100'},
  'expires_at': '2026-12-24T18:45:00+05:30',
};

/// The same block when the server's test mode has settled the order.
final bypassedPaymentJson = <String, dynamic>{
  ...paymentJson,
  'required': false,
  'test_mode': true,
  'key_id': null,
  'razorpay_order_id': null,
  'expires_at': null,
};

Map<String, dynamic> orderSummaryJson(String number) =>
    {'order_number': number, 'status': 'placed', 'status_label': 'Placed', 'total': money(49900), 'item_count': 1};

/// Two published questions of a product, one of them answered.
const questionsJson = [
  {
    'id': 9,
    'question': 'How long do these flowers stay fresh in a vase at home in the summer?',
    'author': 'Priya D.',
    'asked_on': '10-12-2026',
    'answer': 'Five to seven days, when you change the water every day.',
    'answered_on': '11-12-2026',
  },
  {'id': 8, 'question': 'Can I add a card?', 'author': 'Asha K.', 'asked_on': '09-12-2026', 'answer': null},
];

ApiResponse ok(Object? data, [Map<String, dynamic> meta = const {}]) => ApiResponse(data: data, meta: meta);
