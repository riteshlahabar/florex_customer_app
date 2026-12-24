import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/presentation/widgets/notice_strip.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/payment_method.dart';
import '../checkout_view_model.dart';
import 'checkout_card.dart';

/// "03 · Payment method": the online payment the server offers right now.
///
/// It arrives with the quote, so until that lands this says so rather than
/// guessing. When online payment is not offered, or this app cannot take it, it
/// says that the order cannot be placed; the order button stays off for the
/// same reason. In the server's test mode it says no money is taken.
class CheckoutPaymentSection extends ConsumerWidget {
  const CheckoutPaymentSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final checkout = ref.watch(checkoutViewModelProvider);
    final method = checkout.paymentMethod;

    return CheckoutCard(
      title: '03 · Payment method',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (method != null && (checkout.quote?.isTestMode ?? false))
            const NoticeStrip(
              message: 'Test mode: no payment is asked for and no money will be taken for this order.',
              tone: NoticeTone.info,
            )
          else if (method != null) ...[
            _MethodTile(method: method),
            const SizedBox(height: AppDimens.gapMd),
            Text(
              'FLOREX confirms your order once the payment is verified on the server.',
              style: AppText.micro,
            ),
          ] else if (checkout.step == CheckoutStep.quoted)
            const NoticeStrip(
              message: 'Online payment is not available right now, so this order '
                  'cannot be placed. Please try again later or contact FLOREX.',
            )
          else
            Text('Payment details appear once your order is priced.', style: AppText.caption),
        ],
      ),
    );
  }
}

class _MethodTile extends StatelessWidget {
  const _MethodTile({required this.method});

  final PaymentMethod method;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(AppDimens.gapMd),
        decoration: BoxDecoration(
          color: AppColors.blushTint,
          border: Border.all(color: AppColors.accent),
          borderRadius: BorderRadius.circular(AppDimens.radiusLg),
        ),
        child: Row(
          children: [
            const Icon(Icons.credit_card_outlined, size: 18, color: AppColors.berry),
            const SizedBox(width: AppDimens.gapMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(method.label, style: AppText.label.copyWith(color: AppColors.ink)),
                  const SizedBox(height: AppDimens.gapXs),
                  Text(
                    'UPI, credit or debit card, or net banking — choose in the payment window.',
                    style: AppText.micro,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}
