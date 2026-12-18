import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/presentation/widgets/notice_strip.dart';
import '../../../../core/presentation/widgets/toast.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/order.dart';
import '../order_view_models.dart';

/// Cancelling an order, as far as the server still allows it.
///
/// Before processing starts the order is cancelled outright. After that the
/// customer can only ask, and FLOREX decides - so the button, the question and
/// the result all say "request". When neither is possible it shows the
/// server's `cancellation_closed_reason`, or nothing if the server sends none.
class OrderCancellation extends ConsumerStatefulWidget {
  const OrderCancellation({required this.order, super.key});

  final Order order;

  @override
  ConsumerState<OrderCancellation> createState() => _OrderCancellationState();
}

class _OrderCancellationState extends ConsumerState<OrderCancellation> {
  bool _isBusy = false;

  Order get _order => widget.order;

  Future<void> _cancel() async {
    final isRequest = _order.canRequestCancellation;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isRequest ? 'Ask to cancel this order?' : 'Cancel this order?'),
        content: Text(_question(isRequest: isRequest)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep order'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              isRequest ? 'Send request' : 'Cancel order',
              style: AppText.link.copyWith(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    // Taken before the call: the refreshed order redraws this part of the
    // screen, and the confirmation must still reach the customer if this
    // widget has gone by the time the server answers.
    final messenger = ScaffoldMessenger.of(context);
    final number = _order.orderNumber;
    setState(() => _isBusy = true);
    final result = await ref.read(orderDetailViewModelProvider(number).notifier).cancel();
    if (mounted) setState(() => _isBusy = false);

    if (result.failure case final Failure failure) {
      if (mounted) showFailureToast(context, failure);
      return;
    }
    // What the server did, not what was asked: processing may have started
    // since this screen loaded, which turns a cancellation into a request.
    showToastOn(
      messenger,
      result.isCancelled ? 'Order $number cancelled.' : 'Cancellation request for order $number sent to FLOREX.',
    );
  }

  String _question({required bool isRequest}) {
    if (isRequest) {
      return 'FLOREX has started preparing this order, so it cannot be cancelled '
          'straight away. We will review your request and let you know.';
    }
    return _order.payment.isPaid
        ? 'The order will be cancelled and your payment refunded by FLOREX '
            'according to their refund policy.'
        : 'The order will be cancelled. You have not paid anything for it.';
  }

  @override
  Widget build(BuildContext context) {
    if (_order.isAwaitingCancellation) {
      return const NoticeStrip(
        message: 'You asked to cancel this order. FLOREX is reviewing your request.',
        tone: NoticeTone.info,
      );
    }
    if (!_order.isCancellable && !_order.canRequestCancellation) {
      // The server says why when it has a reason; otherwise draw nothing.
      final reason = _order.cancellationClosedReason?.trim() ?? '';
      if (reason.isEmpty) return const SizedBox.shrink();
      return Text(reason, style: AppText.micro.copyWith(color: AppColors.muted));
    }

    return SecondaryButton(
      label: _order.canRequestCancellation ? 'Request cancellation' : 'Cancel this order',
      isBusy: _isBusy,
      onPressed: _cancel,
    );
  }
}
