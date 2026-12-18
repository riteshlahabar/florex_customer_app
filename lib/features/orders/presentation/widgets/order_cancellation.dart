import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
/// the result all say "request". Draws nothing when neither is possible.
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

    setState(() => _isBusy = true);
    final result = await ref.read(orderDetailViewModelProvider(_order.orderNumber).notifier).cancel();
    if (!mounted) return;
    setState(() => _isBusy = false);
    reportMutation(
      context,
      result.failure,
      // What the server did, not what was asked: processing may have started
      // since this screen loaded, which turns a cancellation into a request.
      successMessage: result.isCancelled ? 'Order cancelled' : 'Cancellation request sent to FLOREX',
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
    if (!_order.isCancellable && !_order.canRequestCancellation) return const SizedBox.shrink();

    return SecondaryButton(
      label: _order.canRequestCancellation ? 'Request cancellation' : 'Cancel this order',
      isBusy: _isBusy,
      onPressed: _cancel,
    );
  }
}
