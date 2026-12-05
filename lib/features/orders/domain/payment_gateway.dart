import '../../../core/error/failure.dart';
import 'order.dart';

/// Takes payment for a placed order. The Razorpay implementation is written
/// when the client's keys arrive; until then [UnavailablePaymentGateway] is
/// bound and checkout reports that payment is not live yet.
///
/// The app never decides that a payment succeeded: it hands Razorpay's
/// response to the server, which verifies the signature (business rule 3).
abstract interface class PaymentGateway {
  Future<void> pay(Order order);
}

class UnavailablePaymentGateway implements PaymentGateway {
  const UnavailablePaymentGateway();

  @override
  Future<void> pay(Order order) async =>
      throw const ServiceUnavailableFailure('Online payment is not available yet.');
}
