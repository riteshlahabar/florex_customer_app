import '../../../core/network/api_response.dart';
import 'checkout_details.dart';
import 'order.dart';
import 'order_parts.dart';

/// Pricing and placing an order (checkout only).
abstract interface class CheckoutRepository {
  Future<OrderQuote> quote(CheckoutDetails details);

  /// Throws `PriceChangedFailure` when the total moved since [expectedTotalPaise].
  Future<Order> place(CheckoutDetails details, {required int expectedTotalPaise});
}

/// The customer's order history (account screens only).
abstract interface class OrderHistoryRepository {
  Future<Paged<OrderSummary>> list({int page = 1});
  Future<Order> detail(String orderNumber);
  Future<OrderTracking> tracking(String orderNumber);
  Future<Order> cancel(String orderNumber, {String? reason});
}
