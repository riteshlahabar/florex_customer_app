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
  Future<Paged<OrderSummary>> list({int page = 1});
  Future<Order> detail(String orderNumber);
  Future<OrderTracking> tracking(String orderNumber);

  /// Cancels the order, or once FLOREX has started on it files a request to -
  /// the returned order says which.
  Future<Order> cancel(String orderNumber, {String? reason});
}
