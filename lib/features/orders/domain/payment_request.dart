import 'package:flutter/foundation.dart';

import '../../../core/json/json_reader.dart';

/// The `payment` block the server sends with an order it just placed, or one
/// the customer asked to pay: whether money is still due, and what to open the
/// gateway with.
@immutable
class PaymentRequest {
  const PaymentRequest({required this.isRequired, this.checkout});

  /// Never throws: the order already exists by now, and an odd payment block
  /// must not hide it. Anything but a clear `required: false` is still unpaid.
  static PaymentRequest? maybe(Map<String, dynamic>? json) => json == null
      ? null
      : PaymentRequest(
          isRequired: json['required'] != false,
          checkout: PaymentCheckout.maybe(json),
        );

  /// False when nothing is left to pay: already paid, or the server's test mode.
  final bool isRequired;

  /// Null when the server could not open a payment; Pay now asks again.
  final PaymentCheckout? checkout;
}

/// What the gateway needs to take one payment. The key id is the public one
/// and comes with every payment; no key is ever kept in the app.
@immutable
class PaymentCheckout {
  const PaymentCheckout({
    required this.keyId,
    required this.razorpayOrderId,
    required this.amountPaise,
    required this.currency,
    required this.orderNumber,
    required this.merchantName,
    required this.customerName,
    required this.customerEmail,
    required this.customerContact,
    this.expiresAt,
  });

  static PaymentCheckout? maybe(Map<String, dynamic> json) {
    final prefill = json.objOrNull('prefill') ?? const <String, dynamic>{};
    try {
      return PaymentCheckout(
        keyId: json.str('key_id'),
        razorpayOrderId: json.str('razorpay_order_id'),
        amountPaise: json.integer('amount_paise'),
        currency: json.str('currency'),
        orderNumber: json.str('order_number'),
        merchantName: json.str('name'),
        customerName: prefill.strOrNull('name') ?? '',
        customerEmail: prefill.strOrNull('email') ?? '',
        customerContact: prefill.strOrNull('contact') ?? '',
        expiresAt: DateTime.tryParse(json.strOrNull('expires_at') ?? ''),
      );
    } on FormatException {
      return null;
    }
  }

  final String keyId;
  final String razorpayOrderId;
  final int amountPaise;
  final String currency;
  final String orderNumber;

  /// Shown at the top of the payment window.
  final String merchantName;
  final String customerName;
  final String customerEmail;
  final String customerContact;

  /// When the server stops taking payment for the order, for the payment
  /// window's own time limit. Whether it has passed is the server's call.
  final DateTime? expiresAt;
}
