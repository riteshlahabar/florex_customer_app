import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/error_code.dart';
import '../../../core/error/error_mapper.dart';
import '../../../core/error/failure.dart';
import '../../cart/presentation/cart_view_model.dart';
import '../domain/checkout_details.dart';
import '../domain/order.dart';
import '../domain/order_parts.dart';
import '../domain/payment_method.dart';
import 'current_orders_view_model.dart';
import 'order_providers.dart';

enum CheckoutStep { editing, quoting, quoted, placing, awaitingPayment, done }

@immutable
class CheckoutState {
  const CheckoutState({
    this.step = CheckoutStep.editing,
    this.details,
    this.quote,
    this.paymentMethods,
    this.paymentMethod,
    this.order,
    this.failure,
  });

  final CheckoutStep step;
  final CheckoutDetails? details;
  final OrderQuote? quote;

  /// The methods this customer can use now; null until the first quote.
  final List<PaymentMethod>? paymentMethods;

  /// The one to place with; null while there is a choice still to make.
  final PaymentMethod? paymentMethod;

  /// Set once placed. A cash order then waits for FLOREX and an online one for
  /// its verified payment - never shown as a confirmed sale (rule 5).
  final Order? order;
  final Failure? failure;

  CheckoutState copyWith({CheckoutStep? step, OrderQuote? quote, Order? order, Failure? failure}) =>
      CheckoutState(
        step: step ?? this.step,
        details: details,
        quote: quote ?? this.quote,
        paymentMethods: paymentMethods,
        paymentMethod: paymentMethod,
        order: order ?? this.order,
        failure: failure,
      );
}

/// Quote -> place -> pay; a cash on delivery order is done once placed. The quoted total is sent back when placing; if the
/// price moved, the server answers PRICE_CHANGED and the customer must
/// confirm the new total before trying again.
class CheckoutViewModel extends Notifier<CheckoutState> {
  @override
  CheckoutState build() => const CheckoutState();

  Future<void> requestQuote(CheckoutDetails details) async {
    state = CheckoutState(
      step: CheckoutStep.quoting,
      details: details,
      paymentMethods: state.paymentMethods,
      paymentMethod: state.paymentMethod,
    );
    try {
      final quote = await ref.read(checkoutRepositoryProvider).quote(details);
      if (!ref.mounted) return;
      state = _quoted(details, quote);
    } catch (error) {
      state = state.copyWith(step: CheckoutStep.editing, failure: const ErrorMapper().map(error));
    }
  }

  /// Keeps the customer's choice while it is still offered, and preselects a
  /// method only when it is the only one. A choice that has gone is reported,
  /// so an order is never placed with a method the customer did not see.
  CheckoutState _quoted(CheckoutDetails details, OrderQuote quote) {
    final canPayOnline = ref.read(paymentGatewayProvider).isReady;
    final methods = quote.paymentMethods.where((m) => m.isCod || canPayOnline).toList(growable: false);
    final previous = state.paymentMethod;
    final isGone = previous != null && !methods.contains(previous);

    return CheckoutState(
      step: CheckoutStep.quoted,
      details: details,
      quote: quote,
      paymentMethods: methods,
      paymentMethod: previous != null && !isGone ? previous : (methods.length == 1 ? methods.single : null),
      failure: isGone
          ? BusinessRuleFailure(
              ErrorCode.paymentMethodGone,
              '${previous.label} is no longer available. Please check the payment method.',
            )
          : null,
    );
  }

  void choosePaymentMethod(PaymentMethod method) {
    if (state.step != CheckoutStep.quoted || !(state.paymentMethods ?? const []).contains(method)) return;
    state = CheckoutState(
      step: state.step,
      details: state.details,
      quote: state.quote,
      paymentMethods: state.paymentMethods,
      paymentMethod: method,
    );
  }

  Future<void> placeAndPay() async {
    final details = state.details;
    final quote = state.quote;
    final method = state.paymentMethod;
    if (details == null || quote == null || method == null || state.step != CheckoutStep.quoted) return;

    state = state.copyWith(step: CheckoutStep.placing);
    try {
      final order = await ref
          .read(checkoutRepositoryProvider)
          .place(details, expectedTotalPaise: quote.expectedTotalPaise, paymentMethod: method);
      // The server empties the cart once an order is placed, cash or online,
      // so the cart is reloaded rather than cleared locally.
      ref.invalidate(cartViewModelProvider);
      ref.invalidate(currentOrdersViewModelProvider);
      if (method.isCod) {
        state = state.copyWith(step: CheckoutStep.done, order: order);
        return;
      }
      state = state.copyWith(step: CheckoutStep.awaitingPayment, order: order);
      await ref.read(paymentGatewayProvider).pay(order);
      state = state.copyWith(step: CheckoutStep.done);
    } on PriceChangedFailure catch (failure) {
      // Re-quote so the customer sees, and confirms, the new figures.
      await requestQuote(details);
      state = state.copyWith(failure: failure);
    } catch (error) {
      if (error is BusinessRuleFailure && error.fieldErrors.containsKey('payment_method')) {
        // The method was switched off since the quote: fetch what is left.
        await requestQuote(details);
        state = state.copyWith(failure: error);
        return;
      }
      final step = state.order == null ? CheckoutStep.quoted : CheckoutStep.awaitingPayment;
      state = state.copyWith(step: step, failure: const ErrorMapper().map(error));
    }
  }

  void edit() => state = CheckoutState(
        details: state.details,
        paymentMethods: state.paymentMethods,
        paymentMethod: state.paymentMethod,
      );
}

final checkoutViewModelProvider = NotifierProvider.autoDispose<CheckoutViewModel, CheckoutState>(CheckoutViewModel.new);
