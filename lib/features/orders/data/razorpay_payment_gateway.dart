import 'dart:async';

import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../domain/payment_gateway.dart';
import '../domain/payment_request.dart';

/// Razorpay's payment window. The only file that knows the plugin.
///
/// It listens for as long as it lives, not per payment: on a new listener the
/// plugin hands over an answer an earlier run of the app missed, and that one
/// must not be taken for the payment that is open now. Such an answer is
/// dropped; the server finds an earlier payment on its own.
class RazorpayPaymentGateway implements PaymentGateway {
  RazorpayPaymentGateway() {
    _guarded(() {
      _razorpay
        ..on(Razorpay.EVENT_PAYMENT_SUCCESS, _onSuccess)
        ..on(Razorpay.EVENT_PAYMENT_ERROR, _onError)
        ..on(Razorpay.EVENT_EXTERNAL_WALLET, _onExternalWallet);
    });
  }

  final _razorpay = Razorpay();

  /// The open window; null while there is none.
  ({Completer<PaymentOutcome> closed, String razorpayOrderId})? _window;

  @override
  bool get isReady => true;

  @override
  Future<PaymentOutcome> pay(PaymentCheckout checkout) {
    // Only one window can be open, so an earlier one is gone by now.
    _close(const PaymentCancelled());
    final closed = Completer<PaymentOutcome>();
    _window = (closed: closed, razorpayOrderId: checkout.razorpayOrderId);
    _guarded(() => _razorpay.open(_options(checkout)));
    return closed.future;
  }

  /// Removes the listeners. The gateway is not usable afterwards.
  void dispose() => _razorpay.clear();

  Map<String, dynamic> _options(PaymentCheckout checkout) {
    // Not sent once it has passed on this phone, whose clock may be wrong: the
    // server decides whether the payment still counts.
    final secondsLeft = checkout.expiresAt?.difference(DateTime.now()).inSeconds ?? 0;
    return {
      'key': checkout.keyId,
      'order_id': checkout.razorpayOrderId,
      'amount': checkout.amountPaise,
      'currency': checkout.currency,
      'name': checkout.merchantName,
      'description': 'Order ${checkout.orderNumber}',
      'prefill': {
        'name': checkout.customerName,
        'email': checkout.customerEmail,
        'contact': checkout.customerContact,
      },
      if (secondsLeft > 0) 'timeout': secondsLeft,
    };
  }

  void _onSuccess(PaymentSuccessResponse response) {
    final window = _window;
    if (window == null) return;
    // The order id is the one the server gave, so an answer for another order
    // fails its signature check. A missing value is left to the server too:
    // the customer may have paid, and must not be told otherwise.
    _close(PaymentReceipt(
      razorpayOrderId: window.razorpayOrderId,
      razorpayPaymentId: response.paymentId ?? '',
      razorpaySignature: response.signature ?? '',
    ));
  }

  void _onError(PaymentFailureResponse response) => _close(switch (response.code) {
        Razorpay.PAYMENT_CANCELLED => const PaymentCancelled(),
        Razorpay.NETWORK_ERROR => const PaymentFailed(
            'The connection was lost during the payment. If money has left your account, '
            'please wait a few minutes before you try again.',
          ),
        Razorpay.UNKNOWN_ERROR => PaymentFailed(_readable(response.message)),
        // The rest are faults of the app or the phone, worded for developers.
        _ => const PaymentFailed(),
      });

  /// The wallet's own app would take the money, outside Razorpay and unseen by
  /// the server, so it is not a way to pay here.
  void _onExternalWallet(ExternalWalletResponse response) =>
      _close(const PaymentFailed('This wallet cannot be used here. Please choose another way to pay.'));

  void _close(PaymentOutcome outcome) {
    final window = _window;
    _window = null;
    window?.closed.complete(outcome);
  }

  /// The plugin's calls return nothing to wait for, so an error in one would
  /// otherwise be lost and the payment never end.
  void _guarded(void Function() call) =>
      runZonedGuarded(call, (_, _) => _close(const PaymentFailed()));

  /// Razorpay's reason, unless it is raw data or a placeholder.
  static String? _readable(String? message) {
    final words = message?.trim() ?? '';
    return words.isEmpty || words.startsWith('{') || words == 'undefined' ? null : words;
  }
}
