import 'package:flutter/foundation.dart';

import '../../../core/error/failure.dart';
import 'payment_request.dart';

/// Opens the payment window for an order. The Razorpay implementation is one
/// class plus the binding in `paymentGatewayProvider`; until the keys arrive
/// [UnavailablePaymentGateway] is bound.
///
/// The app never decides that a payment succeeded or failed: whatever comes
/// back here, the server is asked (business rule 3).
abstract interface class PaymentGateway {
  /// Whether this app version can take an online payment at all.
  bool get isReady;

  /// Completes once the payment window has closed, whatever way it closed.
  Future<PaymentOutcome> pay(PaymentCheckout checkout);
}

/// How the payment window closed - not whether the order is paid.
sealed class PaymentOutcome {
  const PaymentOutcome();
}

/// The gateway says the customer paid. Its three values go to the server
/// untouched, which verifies them.
@immutable
final class PaymentReceipt extends PaymentOutcome {
  const PaymentReceipt({
    required this.razorpayOrderId,
    required this.razorpayPaymentId,
    required this.razorpaySignature,
  });

  final String razorpayOrderId;
  final String razorpayPaymentId;
  final String razorpaySignature;
}

/// The customer closed the window.
final class PaymentCancelled extends PaymentOutcome {
  const PaymentCancelled();
}

/// The gateway reported an error, with [message] when it is fit to show.
final class PaymentFailed extends PaymentOutcome {
  const PaymentFailed([this.message]);

  final String? message;
}

class UnavailablePaymentGateway implements PaymentGateway {
  const UnavailablePaymentGateway();

  @override
  bool get isReady => false;

  @override
  Future<PaymentOutcome> pay(PaymentCheckout checkout) async =>
      throw const ServiceUnavailableFailure('Online payment is not available right now.');
}
