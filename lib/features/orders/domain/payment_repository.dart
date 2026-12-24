import 'order.dart';
import 'payment_gateway.dart';

/// Paying for an order that already exists.
abstract interface class PaymentRepository {
  /// Pay now, or again. The returned order carries a fresh `paymentRequest`,
  /// which may say nothing is left to pay: an earlier payment was found.
  Future<Order> payNow(String orderNumber);

  /// Hands the gateway's answer to the server. Only the returned order says
  /// whether it is paid. Safe to repeat.
  Future<Order> verify(PaymentReceipt receipt);

  /// Whether the server is still waiting for this order's payment.
  Future<bool> isAwaitingPayment(String orderNumber);
}
