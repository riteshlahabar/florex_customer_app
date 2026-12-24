import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/order.dart';

/// The top of the order placed screen.
///
/// The happy wording is only for an order the server says is paid. Any other
/// order gets the server's own status words and what they mean for it.
class OrderPlacedHero extends StatelessWidget {
  const OrderPlacedHero({required this.order, super.key});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final isPaid = order.payment.isPaid;
    return Container(
      padding: const EdgeInsets.fromLTRB(AppDimens.gapLg, AppDimens.gapXxl, AppDimens.gapLg, AppDimens.gapXl),
      child: Column(
        children: [
          if (isPaid) ...[
            Text('A LITTLE JOY IS ON ITS WAY', style: AppText.kicker, textAlign: TextAlign.center),
            const SizedBox(height: AppDimens.gapLg),
          ],
          Container(
            width: 62,
            height: 62,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: AppColors.blush, shape: BoxShape.circle),
            child: Icon(isPaid ? Icons.check : Icons.receipt_long_outlined, size: 30, color: AppColors.plum),
          ),
          const SizedBox(height: AppDimens.gapLg),
          Text(
            isPaid ? 'Order placed\nwith love!' : order.statusLabel,
            style: AppText.h1,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppDimens.gapMd),
          Text(_message(isPaid: isPaid), style: AppText.bodySmall, textAlign: TextAlign.center),
        ],
      ),
    );
  }

  String _message({required bool isPaid}) {
    if (isPaid) {
      return 'Thank you for choosing FLOREX. Your flowers are one step closer '
          'to making someone smile.';
    }
    return order.isAwaitingPayment
        ? 'Your order is saved but not paid yet. FLOREX confirms it once your payment is verified.'
        : order.payment.statusLabel;
  }
}
