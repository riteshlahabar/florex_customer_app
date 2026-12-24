import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
    this.paymentMethod,
    this.order,
    this.failure,
  });

  final CheckoutStep step;
  final CheckoutDetails? details;
  final OrderQuote? quote;

  /// How the order will be paid; null until the first quote, and after a quote
  /// that offers no online payment.
  final PaymentMethod? paymentMethod;

  /// Set once placed. It then waits for its verified payment - never shown as
  /// a confirmed sale (rule 5).
  final Order? order;
  final Failure? failure;

  CheckoutState copyWith({CheckoutStep? step, OrderQuote? quote, Order? order, Failure? failure}) =>
      CheckoutState(
        step: step ?? this.step,
        details: details,
        quote: quote ?? this.quote,
        paymentMethod: paymentMethod,
        order: order ?? this.order,
        failure: failure,
      );
}

/// Quote -> place -> pay. The quoted total is sent back when placing; if the
/// price moved, the server answers PRICE_CHANGED and the customer must
/// confirm the new total before trying again.
class CheckoutViewModel extends Notifier<CheckoutState> {
  @override
  CheckoutState build() => const CheckoutState();

  Future<void> requestQuote(CheckoutDetails details) async {
    state = CheckoutState(
      step: CheckoutStep.quoting,
      details: details,
      paymentMethod: state.paymentMethod,
    );
    try {
      final quote = await ref.read(checkoutRepositoryProvider).quote(details);
      if (!ref.mounted) return;
      state = CheckoutState(
        step: CheckoutStep.quoted,
        details: details,
        quote: quote,
        paymentMethod: quote.onlinePayment,
      );
    } catch (error) {
      state = state.copyWith(step: CheckoutStep.editing, failure: const ErrorMapper().map(error));
    }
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
      // The server empties the cart once an order is placed, paid or not,
      // so the cart is reloaded rather than cleared locally.
      ref.invalidate(cartViewModelProvider);
      ref.invalidate(currentOrdersViewModelProvider);
      state = state.copyWith(step: CheckoutStep.awaitingPayment, order: order);
      await ref.read(paymentGatewayProvider).pay(order);
      state = state.copyWith(step: CheckoutStep.done);
    } on PriceChangedFailure catch (failure) {
      // Re-quote so the customer sees, and confirms, the new figures.
      await requestQuote(details);
      state = state.copyWith(failure: failure);
    } catch (error) {
      if (error is BusinessRuleFailure && error.fieldErrors.containsKey('payment_method')) {
        // Online payment was switched off since the quote: ask again.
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
        paymentMethod: state.paymentMethod,
      );
}

final checkoutViewModelProvider = NotifierProvider.autoDispose<CheckoutViewModel, CheckoutState>(CheckoutViewModel.new);
