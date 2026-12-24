import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/presentation/widgets/notice_strip.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../domain/order.dart';
import '../order_payment_view_model.dart';

/// Paying for an order that is still waiting for its payment: Pay now, or why
/// it cannot be paid. Nothing for any other order.
class OrderPaymentPanel extends ConsumerWidget {
  const OrderPaymentPanel({required this.order, super.key});

  final Order order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!order.isAwaitingPayment) return const SizedBox.shrink();

    final provider = orderPaymentViewModelProvider(order.orderNumber);
    final OrderPaymentState(:phase, :message) = ref.watch(provider);

    return Padding(
      padding: const EdgeInsets.only(top: AppDimens.gapLg),
      child: switch (phase) {
        PaymentPhase.unavailable => const NoticeStrip(message: 'Online payment is not available right now.'),
        PaymentPhase.checking => NoticeStrip(
            message: message ?? 'We are checking your payment. Please do not pay again.',
            tone: NoticeTone.info,
            retryLabel: 'Check again',
            onRetry: ref.read(provider.notifier).check,
          ),
        PaymentPhase.closed => message == null ? const SizedBox.shrink() : NoticeStrip(message: message),
        PaymentPhase.ready || PaymentPhase.paying => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (message != null) NoticeStrip(message: message),
              PrimaryButton(
                label: 'Pay now ${order.totals.total.display}',
                isBusy: phase == PaymentPhase.paying,
                onPressed: ref.read(provider.notifier).payNow,
              ),
            ],
          ),
      },
    );
  }
}
