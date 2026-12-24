import 'package:customer_florex_app/features/orders/domain/order.dart';
import 'package:customer_florex_app/features/orders/domain/order_payment.dart';
import 'package:customer_florex_app/features/orders/domain/payment_request.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fixtures.dart';
import '../../support/screen_api_orders.dart';

/// Reading what the server says about an order's payment.
void main() {
  group('the payment block', () {
    test('everything the gateway needs is read', () {
      final payment = PaymentRequest.maybe(paymentJson)!;
      final checkout = payment.checkout!;

      expect(payment.isRequired, isTrue);
      expect((checkout.keyId, checkout.razorpayOrderId), ('rzp_test_abc', 'order_abc'));
      expect((checkout.amountPaise, checkout.currency), (298900, 'INR'));
      expect((checkout.orderNumber, checkout.merchantName), ('FX10248', 'FLOREX'));
      expect(checkout.customerName, 'Asha');
      expect(checkout.customerEmail, 'asha@example.com');
      expect(checkout.customerContact, '+919822001100');
      expect(checkout.expiresAt, DateTime.utc(2026, 12, 24, 13, 15));
    });

    test('nothing to pay, nothing to open, and no block at all', () {
      expect(PaymentRequest.maybe(bypassedPaymentJson)!.isRequired, isFalse);

      final unopened = PaymentRequest.maybe({...paymentJson, 'razorpay_order_id': null})!;
      expect((unopened.isRequired, unopened.checkout), (true, null));

      expect(PaymentRequest.maybe(const {})!.isRequired, isTrue, reason: 'only a clear false means paid');
      expect(Order.fromJson(unpaidOrder).paymentRequest, isNull);
    });
  });

  group('payment wording', () {
    String words(Map<String, dynamic> json) => OrderPayment.fromJson(json).statusLabel;

    test('the server label is shown as given', () {
      expect(words({'payment_status': 'pending', 'payment_status_label': 'Pay at the door'}), 'Pay at the door');
    });

    test('a missing label falls back to words, never the code', () {
      const expected = {
        'pending': 'Payment pending',
        'paid': 'Paid',
        'failed': 'Payment failed',
        'refund_pending': 'Refund pending',
        'partially_refunded': 'Partially refunded',
        'refunded': 'Refunded',
        'on_hold': 'Contact FLOREX for payment status',
        '': 'Contact FLOREX for payment status',
      };
      for (final MapEntry(key: status, value: text) in expected.entries) {
        expect(words({'payment_status': status, 'payment_status_label': ' '}), text);
      }
    });

    test('a missing method label falls back to words, an older cash order included', () {
      String? method(String value) => OrderPayment.fromJson({'payment_method': value}).methodLabel;

      expect(method('razorpay'), 'Online payment');
      expect(method('cod'), 'Cash on delivery');
      expect(method('cheque'), isNull);
    });

    test('the method is a note under the status, unless the status already names it', () {
      expect(OrderPayment.fromJson(paidOrder).methodNote, isNull);
      expect(OrderPayment.fromJson(const {...paidOrder, 'payment_method': 'razorpay'}).methodNote, 'Online payment');
      expect(OrderPayment.fromJson(oldCashOrder).methodNote, isNull);
    });
  });
}
