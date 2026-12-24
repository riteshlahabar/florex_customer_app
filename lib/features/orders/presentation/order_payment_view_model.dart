import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/error_code.dart';
import '../../../core/error/error_mapper.dart';
import '../../../core/error/failure.dart';
import '../../auth/presentation/session_view_model.dart';
import '../domain/order.dart';
import '../domain/payment_gateway.dart';
import '../domain/payment_request.dart';
import 'current_orders_view_model.dart';
import 'order_providers.dart';
import 'order_view_models.dart';

enum PaymentPhase {
  /// Pay now can be offered.
  ready,

  /// This app version has no gateway to pay through.
  unavailable,
  paying,

  /// The customer may have paid and the server has not settled it yet. Pay now
  /// is never offered here.
  checking,

  /// The server says nothing is left to pay, or no longer takes payment.
  closed,
}

@immutable
class OrderPaymentState {
  const OrderPaymentState(this.phase, [this.message]);

  final PaymentPhase phase;

  /// What to tell the customer; null when the phase says it all.
  final String? message;
}

/// Paying for one order: open the gateway, then ask the server.
///
/// Not disposed with the screen: checkout starts the payment and another
/// screen shows it, and a payment being checked must stay so when the customer
/// comes back, or they could be asked to pay twice.
class OrderPaymentViewModel extends Notifier<OrderPaymentState> {
  OrderPaymentViewModel(this.orderNumber);

  final String orderNumber;

  /// Slower each time, past the server's own five-minute reconciliation. After
  /// the last one the customer can still check by hand.
  static const checkDelays = [
    Duration(seconds: 5),
    Duration(seconds: 10),
    Duration(seconds: 15),
    Duration(seconds: 30),
    Duration(minutes: 1),
    Duration(minutes: 2),
    Duration(minutes: 3),
  ];

  /// Kept until the server has seen it, so a lost connection loses nothing.
  PaymentReceipt? _receipt;

  /// The gateway said the customer paid.
  bool _mayHavePaid = false;

  /// Why the window closed unpaid; said only once the server agrees.
  String? _unpaidMessage;

  Timer? _timer;
  int _checksDone = 0;
  bool _isAsking = false;

  @override
  OrderPaymentState build() {
    ref.watch(sessionKeyProvider);
    ref.onDispose(() => _timer?.cancel());
    _receipt = null;
    _mayHavePaid = false;
    _isAsking = false;
    return OrderPaymentState(
      ref.watch(paymentGatewayProvider).isReady ? PaymentPhase.ready : PaymentPhase.unavailable,
    );
  }

  /// Pay now, or again. The server first looks for an earlier payment, so the
  /// customer is not charged twice.
  Future<void> payNow() async {
    if (state.phase != PaymentPhase.ready) return;
    final ref = this.ref;
    state = const OrderPaymentState(PaymentPhase.paying);
    final Order order;
    try {
      order = await ref.read(paymentRepositoryProvider).payNow(orderNumber);
    } catch (error) {
      if (ref.mounted) _payNowRefused(const ErrorMapper().map(error));
      return;
    }
    if (ref.mounted) await start(order.paymentRequest);
  }

  /// Takes the payment the server just described, if it asks for one.
  Future<void> start(PaymentRequest? request) async {
    if (request != null && !request.isRequired) return _close();

    // This run's own ref: after a sign-out it is unmounted, and the answer
    // must not reach the next customer's state.
    final ref = this.ref;
    final gateway = ref.read(paymentGatewayProvider);
    if (!gateway.isReady) {
      state = const OrderPaymentState(PaymentPhase.unavailable);
      return;
    }
    final checkout = request?.checkout;
    if (checkout == null) {
      state = const OrderPaymentState(PaymentPhase.ready, 'The payment could not be opened. Please try again.');
      return;
    }

    state = const OrderPaymentState(PaymentPhase.paying);
    PaymentOutcome outcome;
    try {
      outcome = await gateway.pay(checkout);
    } catch (_) {
      outcome = const PaymentFailed();
    }
    if (!ref.mounted) return;

    _receipt = outcome is PaymentReceipt ? outcome : null;
    _mayHavePaid = outcome is PaymentReceipt;
    _unpaidMessage = switch (outcome) {
      PaymentReceipt() => null,
      PaymentCancelled() => 'The payment window was closed before the payment was finished.',
      PaymentFailed(:final message) => message ?? 'The payment did not go through. Please try again.',
    };
    await check();
  }

  /// Asks the server now, and starts the automatic checks over.
  Future<void> check() {
    _checksDone = 0;
    return _ask();
  }

  Future<void> _ask() async {
    if (_isAsking) return;
    final ref = this.ref;
    final payments = ref.read(paymentRepositoryProvider);
    final receipt = _receipt;
    _timer?.cancel();
    _isAsking = true;
    state = OrderPaymentState(PaymentPhase.checking, state.message);

    final bool isAwaiting;
    try {
      isAwaiting = receipt == null
          ? await payments.isAwaitingPayment(orderNumber)
          : (await payments.verify(receipt)).isAwaitingPayment;
    } catch (error) {
      if (!ref.mounted) return;
      _isAsking = false;
      return _askFailed(const ErrorMapper().map(error));
    }
    if (!ref.mounted) return;

    _isAsking = false;
    _receipt = null;
    if (!isAwaiting) {
      _close();
    } else if (_mayHavePaid) {
      _checkLater(state.message);
    } else {
      state = OrderPaymentState(PaymentPhase.ready, _unpaidMessage);
    }
  }

  void _askFailed(Failure failure) {
    final code = failure is BusinessRuleFailure ? failure.code : null;
    if (code == ErrorCode.paymentVerificationFailed) {
      _receipt = null;
      _mayHavePaid = false;
      state = OrderPaymentState(PaymentPhase.ready, failure.message);
      return;
    }
    // The server answered, so sending the receipt again adds nothing: from now
    // on only its status is read. After a lost connection it is sent again.
    if (failure is BusinessRuleFailure || failure is ValidationFailure || failure is NotFoundFailure) {
      _receipt = null;
    }
    _checkLater(code == ErrorCode.paymentPending ? failure.message : state.message);
  }

  void _checkLater(String? message) {
    state = OrderPaymentState(PaymentPhase.checking, message);
    if (_checksDone < checkDelays.length) _timer = Timer(checkDelays[_checksDone++], _ask);
  }

  void _payNowRefused(Failure failure) {
    const isOver = {
      ErrorCode.orderAlreadyPaid,
      ErrorCode.orderExpired,
      ErrorCode.orderCancelled,
      ErrorCode.orderNotPayable,
    };
    if (failure is BusinessRuleFailure && isOver.contains(failure.code)) {
      _close(failure.message);
    } else {
      state = OrderPaymentState(PaymentPhase.ready, failure.message);
    }
  }

  void _close([String? message]) {
    state = OrderPaymentState(PaymentPhase.closed, message);
    ref.invalidate(orderDetailViewModelProvider(orderNumber));
    ref.invalidate(ordersListViewModelProvider);
    ref.invalidate(currentOrdersViewModelProvider);
  }
}

final orderPaymentViewModelProvider =
    NotifierProvider.family<OrderPaymentViewModel, OrderPaymentState, String>(OrderPaymentViewModel.new);
