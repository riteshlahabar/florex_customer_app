import '../../../core/network/api_response.dart';
import 'checkout_details.dart';
import 'order.dart';
import 'order_parts.dart';
import 'payment_method.dart';

/// Pricing and placing an order (checkout only).
abstract interface class CheckoutRepository {
  Future<OrderQuote> quote(CheckoutDetails details);

  /// Throws `PriceChangedFailure` when the total moved since [expectedTotalPaise].
  Future<Order> place(
    CheckoutDetails details, {
    required int expectedTotalPaise,
    required PaymentMethod paymentMethod,
  });
}

/// The customer's order history (account screens only).
abstract interface class OrderHistoryRepository {
  /// Newest first. [perPage] defaults to the server's page size (10, at most 60).
  /// [scope] narrows to the orders still on their way; [search] matches the
  /// order number on the server, across every order and not just one page.
  Future<Paged<OrderSummary>> list({int page = 1, int? perPage, OrderListScope? scope, String? search});
  Future<Order> detail(String orderNumber);
  Future<OrderTracking> tracking(String orderNumber);

  /// Cancels the order, or once FLOREX has started on it files a request to -
  /// the returned order says which.
  Future<Order> cancel(String orderNumber, {String? reason});
}

/// Which orders `GET /orders?status=` returns.
enum OrderListScope {
  /// Still on their way: awaiting confirmation, confirmed, processing,
  /// packed or dispatched (decided by the server).
  active('active');

  const OrderListScope(this.value);

  final String value;
}
