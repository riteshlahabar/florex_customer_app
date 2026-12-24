import 'package:flutter/foundation.dart';

import '../../../core/json/json_reader.dart';
import 'payment_method.dart';

/// How an order is paid and where that stands, in words.
///
/// The server's `*_label` is shown as given. The wording here only stands in
/// when a label is missing, so a code such as `refund_pending` never reaches
/// the screen.
@immutable
class OrderPayment {
  const OrderPayment({required this.isPaid, required this.statusLabel, this.methodLabel});

  factory OrderPayment.fromJson(Map<String, dynamic> json) {
    final method = json.strOrNull('payment_method') ?? '';
    final status = json.strOrNull('payment_status') ?? '';
    return OrderPayment(
      isPaid: status == 'paid',
      statusLabel: _given(json, 'payment_status_label') ?? _statusWords(status),
      methodLabel: _given(json, 'payment_method_label') ??
          switch (method) {
            PaymentMethod.razorpay => 'Online payment',
            // No longer offered, but older orders in the history still have it.
            'cod' => 'Cash on delivery',
            _ => null,
          },
    );
  }

  /// Only ever the server's verdict.
  final bool isPaid;
  final String statusLabel;

  /// Null when the server did not say; the row is left out.
  final String? methodLabel;

  /// The method as a note under the status, or null when the status already
  /// names it (an older order's "Pay cash on delivery" over "Cash on delivery").
  String? get methodNote {
    final method = methodLabel;
    if (method == null) return null;
    return statusLabel.toLowerCase().contains(method.toLowerCase()) ? null : method;
  }

  static String? _given(Map<String, dynamic> json, String key) {
    final label = json.strOrNull(key)?.trim() ?? '';
    return label.isEmpty ? null : label;
  }

  static String _statusWords(String status) => switch (status) {
        'pending' => 'Payment pending',
        'paid' => 'Paid',
        'failed' => 'Payment failed',
        'refund_pending' => 'Refund pending',
        'partially_refunded' => 'Partially refunded',
        'refunded' => 'Refunded',
        _ => 'Contact FLOREX for payment status',
      };
}
