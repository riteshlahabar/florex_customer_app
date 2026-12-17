import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/presentation/widgets/notice_strip.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/payment_gateway.dart';
import '../order_providers.dart';
import 'checkout_card.dart';

/// "03 · Payment method".
///
/// FLOREX is prepaid-only and the actual instrument - UPI, card or net
/// banking - is chosen inside the payment gateway's own window, so this is
/// one row rather than radio buttons the API has no field for. When no
/// gateway is bound yet it says so here, before the customer tries to pay.
class CheckoutPaymentSection extends ConsumerWidget {
  const CheckoutPaymentSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLive = ref.watch(paymentGatewayProvider) is! UnavailablePaymentGateway;

    return CheckoutCard(
      title: '03 · Payment method',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!isLive)
            const NoticeStrip(
              message: 'Online payment is not switched on yet. You can place this '
                  'order, and it will wait as unpaid until payment is live.',
              tone: NoticeTone.warning,
            ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8FB),
              border: Border.all(color: AppColors.accent),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF0F6),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.bolt_outlined, size: 17, color: AppColors.accent),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Online prepaid payment',
                        style: AppText.caption.copyWith(
                          color: AppColors.ink,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'UPI, credit or debit card, or net banking — choose in the '
                        'payment window.',
                        style: AppText.micro.copyWith(fontSize: 9),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDimens.gapMd),
          Text(
            'Prepaid orders only. Cash on delivery is not available. FLOREX confirms '
            'your order once the payment is verified on the server.',
            style: AppText.micro,
          ),
        ],
      ),
    );
  }
}
