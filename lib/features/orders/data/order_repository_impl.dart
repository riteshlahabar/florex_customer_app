import '../../../core/error/failure.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_response.dart';
import '../domain/checkout_details.dart';
import '../domain/order.dart';
import '../domain/order_parts.dart';
import '../domain/order_repository.dart';
import '../domain/payment_method.dart';

class OrderRepositoryImpl implements CheckoutRepository, OrderHistoryRepository {
  OrderRepositoryImpl(this._api);

  final ApiClient _api;

  static final _orderNumber = RegExp(r'^[A-Z]{2}\d{1,12}$');

  @override
  Future<OrderQuote> quote(CheckoutDetails details) async =>
      OrderQuote.fromJson((await _api.post('/orders/quote', body: details.quoteJson())).object);

  @override
  Future<Order> place(
    CheckoutDetails details, {
    required int expectedTotalPaise,
    required PaymentMethod paymentMethod,
  }) async =>
      Order.fromJson(
        (await _api.post('/orders', body: {
          ...details.placeJson(expectedTotalPaise),
          'payment_method': paymentMethod.value,
        }))
            .object,
      );

  @override
  Future<Paged<OrderSummary>> list({int page = 1, int? perPage, OrderListScope? scope, String? search}) async {
    final term = search?.trim();
    final response = await _api.get('/orders', query: {
      'page': page,
      'per_page': ?perPage,
      'status': ?scope?.value,
      if (term != null && term.isNotEmpty) 'q': term,
    });
    return Paged(
      items: response.objects.map(OrderSummary.fromJson).toList(growable: false),
      meta: PageMeta.fromMeta(response.meta),
    );
  }

  @override
  Future<Order> detail(String orderNumber) async =>
      Order.fromJson((await _api.get('/orders/${_checked(orderNumber)}')).object);

  @override
  Future<OrderTracking> tracking(String orderNumber) async =>
      OrderTracking.fromJson((await _api.get('/orders/${_checked(orderNumber)}/tracking')).object);

  @override
  Future<Order> cancel(String orderNumber, {String? reason}) async => Order.fromJson(
        (await _api.post('/orders/${_checked(orderNumber)}/cancel', body: {
          if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
        }))
            .object,
      );

  /// Order numbers come from deep links and push payloads too, so they are
  /// shape-checked before going into a path.
  String _checked(String orderNumber) {
    final value = orderNumber.trim().toUpperCase();
    if (!_orderNumber.hasMatch(value)) throw const NotFoundFailure();
    return value;
  }
}
