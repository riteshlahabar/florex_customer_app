import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/core_providers.dart';
import '../data/order_repository_impl.dart';
import '../data/payment_repository_impl.dart';
import '../domain/order_repository.dart';
import '../domain/payment_gateway.dart';
import '../domain/payment_repository.dart';

final _orderRepositoryImplProvider = Provider<OrderRepositoryImpl>((ref) => OrderRepositoryImpl(ref.watch(apiClientProvider)));

final checkoutRepositoryProvider = Provider<CheckoutRepository>((ref) => ref.watch(_orderRepositoryImplProvider));

final orderHistoryRepositoryProvider = Provider<OrderHistoryRepository>((ref) => ref.watch(_orderRepositoryImplProvider));

final paymentRepositoryProvider = Provider<PaymentRepository>((ref) => PaymentRepositoryImpl(ref.watch(apiClientProvider)));

/// Replaced by the Razorpay gateway once the client's keys arrive.
final paymentGatewayProvider = Provider<PaymentGateway>((ref) => const UnavailablePaymentGateway());
