import '../../../core/error/failure.dart';
import 'order.dart';

/// Takes payment for a placed order. The Razorpay implementation is written
/// when the client's keys arrive; until then [UnavailablePaymentGateway] is
/// bound: the order is placed, stays unpaid, and is shown as awaiting payment.
///
/// The app never decides that a payment succeeded: it hands Razorpay's
/// response to the server, which verifies the signature (business rule 3).
abstract interface class PaymentGateway {
  /// Whether this app version can take an online payment at all.
  bool get isReady;

  Future<void> pay(Order order);
}

class UnavailablePaymentGateway implements PaymentGateway {
  const UnavailablePaymentGateway();

  @override
  bool get isReady => false;

  @override
  Future<void> pay(Order order) async =>
      throw const ServiceUnavailableFailure('Online payment is not available yet.');
}
