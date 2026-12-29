import 'package:customer_florex_app/core/network/api_client.dart';
import 'package:customer_florex_app/core/network/api_response.dart';

import 'fake_adapter.dart';
import 'fixtures.dart';
import 'screen_api_orders.dart';

/// Answers every screen with full, deliberately long but realistic content, so
/// a layout test sees wrapped names, both prices and every optional line.
class ScreenApi implements ApiClient {
  ScreenApi({
    this.paymentMethods = const [razorpayJson],
    this.isTestMode = false,
    this.payment = paymentJson,
    Map<String, dynamic> order = const {},
  }) : _order = {...unpaidOrder, ...order};

  /// What the quote offers.
  final List<Map<String, String>> paymentMethods;

  /// The server's payment test mode, as the quote reports it.
  final bool isTestMode;

  /// Sent with a placed order, and with one asked to be paid.
  final Map<String, dynamic> payment;

  /// What each quote in turn totals; the last one repeats.
  List<int> quoteTotals = const [298900];
  int _quotes = 0;

  /// What verifying the payment changes on the order.
  Map<String, dynamic> afterVerify = const {};

  /// An order still waiting for its payment unless a test says otherwise.
  final Map<String, dynamic> _order;

  /// What cancelling changes on the order.
  Map<String, dynamic> afterCancel = const {};

  /// Who `/me` says is signed in; a test changes it as staff would.
  Map<String, dynamic> me = {...userJson(), 'name': 'Priya Deshmukh', 'joined_on': '01-04-2026'};

  /// The last body sent to each path.
  final Map<String, Object?> posted = {};

  static const _page = {'current_page': 1, 'last_page': 2, 'per_page': 20, 'total': 24};

  static const _categories = [
    {'id': 1, 'name': 'Bouquets', 'slug': 'bouquets', 'product_count': 24},
    {'id': 2, 'name': 'Anniversary Flowers', 'slug': 'anniversary', 'product_count': 8},
    {'id': 3, 'name': 'Garlands', 'slug': 'garlands', 'product_count': 1},
  ];

  static Map<String, dynamic> _card(int id, String name, {bool available = true}) => {
        'id': id,
        'name': name,
        'slug': 'product-$id',
        'category': {'name': 'Anniversary Flowers'},
        'price': money(149900),
        'mrp': money(189900),
        'discount_percent': 21,
        'rating': {'average': 4.5, 'count': 128},
        'is_featured': available,
        'is_available': available,
      };

  static final _cards = [
    _card(1, 'Red Roses and White Lilies Premium Bouquet'),
    _card(2, 'Marigold Garland'),
    _card(3, 'Orchids', available: false),
  ];

  static const _review = {
    'id': 1,
    'rating': 5,
    'author': 'Priya Deshmukh',
    'is_verified': true,
    'posted_on': '12-12-2026',
    'body': 'The flowers arrived fresh and on time, and my mother loved every single one of them. '
        'The bouquet looked exactly like the photograph and lasted more than a week.',
  };

  static const _questions = [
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

  static const _faqs = [
    {'id': 1, 'question': 'Can I choose a delivery time for my order?', 'answer': 'Yes, choose a slot at checkout.'},
  ];

  static final _cart = {
    ...cartJson(),
    'items': [
      {
        'id': 7,
        'quantity': 2,
        'variant': {'id': 3, 'name': 'Two dozen stems', 'sku': 'FLO-ROSE-024'},
        'product': {'id': 5, 'name': 'Red Roses and White Lilies Premium Bouquet', 'slug': 'red-roses'},
        'unit_price': money(149900),
        'current_unit_price': money(159900),
        'price_changed': true,
        'line_total': money(299800),
        'is_available': false,
      },
    ],
    'totals': {...orderTotals, 'item_count': 12},
    'has_unavailable_items': true,
  };

  static final _home = [
    {
      'id': 1,
      'type': 'hero_slider',
      'items': [
        for (var id = 1; id < 3; id++)
          {
            'id': id,
            'title': 'Flowers that speak from the heart',
            'subtitle': 'Fresh from Nashik',
            'cta_text': 'Discover the collection',
          },
      ],
    },
    {
      'id': 2,
      'type': 'category_grid',
      'title': 'Shop by occasion',
      'subtitle': 'Find the right flowers',
      'items': _categories,
    },
    {'id': 3, 'type': 'product_carousel', 'title': 'Favourites, freshly picked.', 'items': _cards},
    {
      'id': 4,
      'type': 'cta_strip',
      'title': 'Make every day bloom',
      'subtitle': 'Celebrate with flowers',
      'config': {
        'text': 'Book ahead for birthdays and anniversaries.',
        'button_label': 'Discover the collection',
        'background_image': '/strip.jpg',
      },
    },
    {
      'id': 5,
      'type': 'usp_badges',
      'config': {
        'badges': [
          {'icon': 'clock', 'label': 'Beautifully planned, never rushed', 'text': 'Choose a date and a time slot.'},
        ],
      },
    },
    {'id': 6, 'type': 'testimonials', 'title': 'Loved by flower lovers', 'items': [_review]},
    {'id': 7, 'type': 'faq_list', 'title': 'Good to know', 'items': _faqs},
  ];

  static final _product = {
    'product': {
      ..._cards.first,
      'sku': 'FLO-ROSE-024',
      'description': 'Hand-tied roses and lilies.',
      'contains': ['24 red roses', '6 white lilies'],
      'images': <Object>[],
      'colours': _colours,
      'price_from': money(149900),
      'flower_type': 'Hybrid tea rose and Asiatic lily',
      'variety': 'Taj Mahal',
      'grade': 'Premium',
      'labels': ['seasonal', 'popular', 'best_selling'],
      'stock_status': 'low_stock',
      'variants': [
        for (final (i, name) in ['One dozen stems', 'Two dozen stems', 'Deluxe'].indexed)
          {
            'id': i,
            'name': name,
            'sku': 'S$i',
            'price': money(149900),
            'mrp': money(189900),
            'discount_percent': 21,
            // Any quantity of the first two; Deluxe from 10, in steps of 5.
            if (i == 2) ...{'min_quantity': 10, 'quantity_step': 5, 'max_quantity': 95, 'stems_per_pack': 12},
            if (i == 2) 'stock_status': 'low_stock',
          },
      ],
    },
    'related': _cards,
    'reviews': {'data': [_review], 'meta': _page},
    'approved_review_count': 96,
  };

  static const _colours = [
    {'id': 1, 'name': 'Red', 'slug': 'red', 'hex': '#c01030'},
    {'id': 2, 'name': 'White', 'slug': 'white', 'hex': '#ffffff'},
  ];

  static const address = {
    'id': 1,
    'label': 'Delivery address',
    'recipient_name': 'Priya Deshmukh',
    'recipient_phone': '9876543210',
    'pincode': '422013',
    'area': 'Gangapur Road',
    'city': 'Nashik',
    'landmark': 'Near the college',
    'district': 'Nashik',
    'state': 'Maharashtra',
    'full_address': 'Flat 12, Shanti Residency',
    'is_default': true,
  };

  /// Every path read, in order.
  final List<String> gets = [];

  @override
  Future<ApiResponse> get(String path, {Map<String, dynamic>? query}) async {
    gets.add(path);
    queries.add(query);
    return _answer(path, query);
  }

  /// The query of each read, in the same order as [gets].
  final List<Map<String, dynamic>?> queries = [];

  ApiResponse _answer(String path, Map<String, dynamic>? query) => switch (path) {
        '/me' => ok(me),
        '/cart' => ok(_cart),
        '/categories' => ok(_categories),
        '/colours' => ok(_colours),
        '/products' || '/search' || '/wishlist' => ok(_cards, _page),
        '/content/home' => ok(_home),
        '/content/faqs' => ok([
            {'category': 'Delivery', 'items': _faqs},
          ]),
        '/content/bootstrap' => ok({
            'settings': {
              'brand.name': 'FLOREX',
              'contact.topics': ['Order or delivery question', 'Feedback'],
            },
          }),
        '/delivery/dates' => ok([
            for (final day in ['24', '25', '26']) {'date': '$day-12-2026', 'iso': '2026-12-$day'},
          ]),
        '/delivery/slots' => ok([
            for (final (i, label) in ['Morning (9 AM - 12 PM)', 'Evening (4 PM - 8 PM)', 'Noon'].indexed)
              {'slot_id': i, 'label': label, 'date': '24-12-2026', 'remaining': 4, 'is_available': i < 2},
          ]),
        '/addresses' => ok([address]),
        '/orders' => orderListAnswer(_order, query, _page),
        '/notifications' => ok([
            {
              'id': 'a',
              'title': 'Your order FX10248 is out for delivery',
              'body': 'It will arrive in your chosen slot.',
              'created_at': '12-12-2026 10:30',
            },
          ], _page),
        '/notifications/unread-count' => ok({'unread_count': 12}),
        _ when path.startsWith('/products/') && path.endsWith('/questions') => ok(_questions, _page),
        _ when path.startsWith('/products/') => ok(_product),
        _ when path.startsWith('/content/pages/') => ok({'slug': 'about', 'title': 'About', 'body': '<p>FLOREX.</p>'}),
        _ when path.startsWith('/payments/') => ok(_order),
        _ when path.startsWith('/orders/') => ok({
            'order': _order,
            'timeline': orderTimeline,
          }),
        _ => ok(const <String, dynamic>{}),
      };

  @override
  Future<ApiResponse> post(String path, {Object? body, Map<String, dynamic>? query}) async {
    posted[path] = body;
    if (path.endsWith('/cancel')) _order.addAll(afterCancel);
    if (path == '/payments/verify') _order.addAll(afterVerify);
    return switch (path) {
      '/orders/quote' => ok({
          ...quoteJson(
            quoteTotals[_quotes < quoteTotals.length ? _quotes++ : quoteTotals.length - 1],
            methods: paymentMethods,
            isTestMode: isTestMode,
          ),
          ...{...orderTotals}..remove('total'),
          'items': [orderLine],
        }),
      '/payments/verify' => ok(_order),
      _ when path == '/orders' || path.endsWith('/pay') => ok({..._order, 'payment': payment}),
      _ when path.endsWith('/cancel') => ok(_order),
      _ => ok(const {'resend_in_seconds': 45, 'expires_in_seconds': 600, 'code_length': 6}),
    };
  }

  @override
  Future<ApiResponse> patch(String path, {Object? body, Map<String, dynamic>? query}) async =>
      ok(const <String, dynamic>{});

  @override
  Future<ApiResponse> delete(String path, {Map<String, dynamic>? query}) async => ok(const <String, dynamic>{});
}
