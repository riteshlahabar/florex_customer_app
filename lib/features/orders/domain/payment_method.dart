import 'package:flutter/foundation.dart';

import '../../../core/json/json_reader.dart';

/// A way to pay that the server offers right now, worded by the server.
/// Every order is prepaid online, so [razorpay] is the only one checkout uses.
@immutable
class PaymentMethod {
  const PaymentMethod({required this.value, required this.label});

  factory PaymentMethod.fromJson(Map<String, dynamic> json) =>
      PaymentMethod(value: json.str('value'), label: json.str('label'));

  static const razorpay = 'razorpay';

  /// Sent back as `payment_method` when placing.
  final String value;
  final String label;

  @override
  bool operator ==(Object other) => other is PaymentMethod && other.value == value;

  @override
  int get hashCode => value.hashCode;
}
