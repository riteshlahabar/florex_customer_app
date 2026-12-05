import 'package:customer_florex_app/core/network/api_response.dart';

import 'fake_adapter.dart';

Map<String, dynamic> cartJson({int itemCount = 1, int totalPaise = 49900}) => {
      'items': [
        {
          'id': 7,
          'quantity': itemCount,
          'variant': {'id': 3, 'name': '12 stems', 'product': {'name': 'Red Roses', 'slug': 'red-roses', 'image': null}},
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

Map<String, dynamic> userJson() => {'id': 1, 'name': 'Asha', 'phone': '9876543210', 'email': null};

Map<String, dynamic> quoteJson(int expectedTotalPaise) => {
      'items': [],
      'subtotal': money(expectedTotalPaise),
      'discount': money(0),
      'delivery_charge': money(0),
      'tax': money(0),
      'total': money(expectedTotalPaise),
      'expected_total_paise': expectedTotalPaise,
    };

Map<String, dynamic> orderSummaryJson(String number) =>
    {'order_number': number, 'status': 'placed', 'status_label': 'Placed', 'total': money(49900), 'item_count': 1};

ApiResponse ok(Object? data, [Map<String, dynamic> meta = const {}]) => ApiResponse(data: data, meta: meta);
