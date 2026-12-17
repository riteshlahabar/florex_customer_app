import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/presentation/widgets/async_view.dart';
import '../../../../core/presentation/widgets/badges.dart';
import '../../../../core/presentation/widgets/florex_app_bar.dart';
import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/presentation/widgets/notice_strip.dart';
import '../../../../core/presentation/widgets/panels.dart';
import '../../../../core/presentation/widgets/price_line.dart';
import '../../../../core/presentation/widgets/section_heading.dart';
import '../../../../core/presentation/widgets/toast.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../app/presentation/router/navigation.dart';
import '../../domain/order.dart';
import '../order_view_models.dart';
import '../widgets/order_timeline.dart';

/// One order: its timeline, its facts, its lines, and cancelling it.
///
/// Status wording is always the server's `status_label`, so an order that is
/// only awaiting confirmation never reads as confirmed.
class OrderDetailsScreen extends ConsumerStatefulWidget {
  const OrderDetailsScreen({required this.orderNumber, super.key});

  final String orderNumber;

  @override
  ConsumerState<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends ConsumerState<OrderDetailsScreen> {
  bool _isCancelling = false;

  Future<void> _cancel() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel this order?'),
        content: const Text(
          'The order will be cancelled and any payment refunded by FLOREX '
          'according to their refund policy.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep order'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              'Cancel order',
              style: AppText.link.copyWith(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isCancelling = true);
    final failure =
        await ref.read(orderDetailViewModelProvider(widget.orderNumber).notifier).cancel();
    if (!mounted) return;
    setState(() => _isCancelling = false);
    reportMutation(context, failure, successMessage: 'Order cancelled');
  }

  @override
  Widget build(BuildContext context) {
    final tracking = ref.watch(orderDetailViewModelProvider(widget.orderNumber));

    return Scaffold(
      appBar: const FlorexTitleBar(title: 'Order Details'),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(orderDetailViewModelProvider(widget.orderNumber)),
        child: AsyncView<OrderTracking>(
          value: tracking,
          onRetry: () => ref.invalidate(orderDetailViewModelProvider(widget.orderNumber)),
          builder: (context, data) => _Body(
            tracking: data,
            isCancelling: _isCancelling,
            onCancel: _cancel,
          ),
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.tracking, required this.isCancelling, required this.onCancel});

  final OrderTracking tracking;
  final bool isCancelling;
  final VoidCallback onCancel;

  Order get _order => tracking.order;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(17, 17, 17, AppDimens.gapXl),
        children: [
          _Hero(order: _order),
          const SizedBox(height: AppDimens.gapXl),
          if (_order.rejectionReason case final String reason)
            NoticeStrip(message: reason, tone: NoticeTone.error),
          SectionHeading(title: 'Order timeline', style: AppText.h3),
          const SizedBox(height: AppDimens.gapMd),
          OrderTimeline(entries: tracking.timeline),
          const SizedBox(height: AppDimens.gapXl),
          SectionHeading(title: 'Order information', style: AppText.h3),
          const SizedBox(height: AppDimens.gapMd),
          FlorexCard(
            padding: const EdgeInsets.all(15),
            child: Column(
              children: [
                TotalRow(label: 'Order reference', value: _order.orderNumber),
                if (_order.placedOn case final date?)
                  TotalRow(label: 'Order date', value: date.display),
                TotalRow(
                  label: 'Delivery date',
                  value: _order.deliveryDate?.display ?? 'To be scheduled',
                  note: _order.slotLabel,
                ),
                TotalRow(
                  label: 'Payment status',
                  value: _order.paymentStatus.isEmpty ? '—' : _order.paymentStatus,
                ),
                TotalRow(label: 'Delivery type', value: 'Advance pre-booking'),
                if (_order.couponCode case final String code)
                  TotalRow(label: 'Coupon', value: code),
              ],
            ),
          ),
          const SizedBox(height: AppDimens.gapXl),
          SectionHeading(title: 'Flowers in this order', style: AppText.h3),
          const SizedBox(height: AppDimens.gapMd),
          FlorexCard(
            padding: const EdgeInsets.all(15),
            child: Column(
              children: [
                for (final line in _order.lines)
                  TotalRow(
                    label: line.productName,
                    note: [
                      if (line.variantName case final String variant) variant,
                      'Qty ${line.quantity} × ${line.unitPrice.display}',
                    ].join(' · '),
                    value: line.lineTotal.display,
                  ),
                const Divider(height: 20),
                TotalRow(label: 'Subtotal', value: _order.totals.subtotal.display),
                if (!_order.totals.discount.isZero)
                  TotalRow(
                    label: 'Discount',
                    value: '− ${_order.totals.discount.display}',
                    isCredit: true,
                  ),
                TotalRow(label: 'Delivery', value: _order.totals.deliveryCharge.display),
                if (!_order.totals.tax.isZero)
                  TotalRow(label: 'Taxes', value: _order.totals.tax.display),
                TotalRow(
                  label: 'Total',
                  value: _order.totals.total.display,
                  isEmphasised: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDimens.gapXl),
          SectionHeading(title: 'Delivering to', style: AppText.h3),
          const SizedBox(height: AppDimens.gapMd),
          TintedPanel(
            color: AppColors.blushTint,
            padding: const EdgeInsets.all(15),
            child: Text(
              '${_order.recipientName}\n${_order.fullAddress}\nNashik – ${_order.pincode}',
              style: AppText.caption,
            ),
          ),
          const SizedBox(height: AppDimens.gapXl),
          if (_order.isCancellable)
            SecondaryButton(
              label: 'Cancel this order',
              isBusy: isCancelling,
              onPressed: onCancel,
            ),
          const SizedBox(height: AppDimens.gapSm),
          PrimaryButton(
            label: 'Back to my orders',
            onPressed: () => context.go(Routes.orders),
          ),
          const SizedBox(height: AppDimens.gapSm),
          SecondaryButton(
            label: 'Contact customer support',
            onPressed: () => context.goTo(Routes.help),
          ),
        ],
      );
}

class _Hero extends StatelessWidget {
  const _Hero({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) => TintedPanel(
        color: AppColors.blushTint,
        padding: const EdgeInsets.all(AppDimens.gapLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('ORDER DETAILS', style: AppText.kickerSmall.copyWith(color: AppColors.accent)),
            const SizedBox(height: AppDimens.gapSm),
            Text(order.orderNumber, style: AppText.h2.copyWith(fontSize: 24)),
            const SizedBox(height: 6),
            Text(
              'Your order timeline and scheduled delivery information.',
              style: AppText.caption,
            ),
            const SizedBox(height: AppDimens.gapMd),
            Row(
              children: [
                Expanded(
                  child: Text('Current order status', style: AppText.micro),
                ),
                StatusPill.forOrderStatus(order.status, label: order.statusLabel),
              ],
            ),
          ],
        ),
      );
}
