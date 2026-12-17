import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/error_mapper.dart';
import '../../../core/error/failure.dart';
import '../../cart/presentation/cart_view_model.dart';
import '../domain/checkout_details.dart';
import '../domain/order.dart';
import '../domain/order_parts.dart';
import 'order_providers.dart';

enum CheckoutStep { editing, quoting, quoted, placing, awaitingPayment, done }

@immutable
class CheckoutState {
  const CheckoutState({this.step = CheckoutStep.editing, this.details, this.quote, this.order, this.failure});

  final CheckoutStep step;
  final CheckoutDetails? details;
  final OrderQuote? quote;

  /// Set once placed. Its status is `pending_payment` until the server has
  /// verified payment - never shown as a confirmed sale (rule 5).
  final Order? order;
  final Failure? failure;

  CheckoutState copyWith({CheckoutStep? step, CheckoutDetails? details, OrderQuote? quote, Order? order, Failure? failure}) =>
      CheckoutState(
        step: step ?? this.step,
        details: details ?? this.details,
        quote: quote ?? this.quote,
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
    state = CheckoutState(step: CheckoutStep.quoting, details: details);
    try {
      final quote = await ref.read(checkoutRepositoryProvider).quote(details);
      state = state.copyWith(step: CheckoutStep.quoted, quote: quote);
    } catch (error) {
      state = state.copyWith(step: CheckoutStep.editing, failure: const ErrorMapper().map(error));
    }
  }

  Future<void> placeAndPay() async {
    final details = state.details;
    final quote = state.quote;
    if (details == null || quote == null || state.step != CheckoutStep.quoted) return;

    state = state.copyWith(step: CheckoutStep.placing);
    try {
      final order = await ref
          .read(checkoutRepositoryProvider)
          .place(details, expectedTotalPaise: quote.expectedTotalPaise);
      // The server consumes the cart the moment the order is created, paid or
      // not - so the cart is refreshed here rather than after payment, or an
      // abandoned payment would leave a cart badge the server no longer has.
      ref.invalidate(cartViewModelProvider);
      state = state.copyWith(step: CheckoutStep.awaitingPayment, order: order);
      await ref.read(paymentGatewayProvider).pay(order);
      state = state.copyWith(step: CheckoutStep.done);
    } on PriceChangedFailure catch (failure) {
      // Re-quote so the customer sees, and confirms, the new figures.
      await requestQuote(details);
      state = state.copyWith(failure: failure);
    } catch (error) {
      final step = state.order == null ? CheckoutStep.quoted : CheckoutStep.awaitingPayment;
      state = state.copyWith(step: step, failure: const ErrorMapper().map(error));
    }
  }

  void edit() => state = CheckoutState(details: state.details);
}

final checkoutViewModelProvider = NotifierProvider.autoDispose<CheckoutViewModel, CheckoutState>(CheckoutViewModel.new);
