import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/core_providers.dart';
import '../data/order_repository_impl.dart';
import '../data/payment_repository_impl.dart';
import '../data/razorpay_payment_gateway.dart';
import '../domain/order_repository.dart';
import '../domain/payment_gateway.dart';
import '../domain/payment_repository.dart';

final _orderRepositoryImplProvider = Provider<OrderRepositoryImpl>((ref) => OrderRepositoryImpl(ref.watch(apiClientProvider)));

final checkoutRepositoryProvider = Provider<CheckoutRepository>((ref) => ref.watch(_orderRepositoryImplProvider));

final orderHistoryRepositoryProvider = Provider<OrderHistoryRepository>((ref) => ref.watch(_orderRepositoryImplProvider));

final paymentRepositoryProvider = Provider<PaymentRepository>((ref) => PaymentRepositoryImpl(ref.watch(apiClientProvider)));

/// One for the whole app, so its listeners are attached once. Razorpay's window
/// exists on Android and iOS only.
final paymentGatewayProvider = Provider<PaymentGateway>((ref) {
  if (defaultTargetPlatform != TargetPlatform.android && defaultTargetPlatform != TargetPlatform.iOS) {
    return const UnavailablePaymentGateway();
  }
  final gateway = RazorpayPaymentGateway();
  ref.onDispose(gateway.dispose);
  return gateway;
});
