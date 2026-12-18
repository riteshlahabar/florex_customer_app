import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/presentation/widgets/notice_strip.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/payment_method.dart';
import '../checkout_view_model.dart';
import 'checkout_card.dart';

/// "03 · Payment method": the methods the server offers right now.
///
/// They arrive with the quote, so until it lands this says so rather than
/// guessing. With nothing to choose from, it says that the order cannot be
/// placed; the order button stays off for the same reason.
class CheckoutPaymentSection extends ConsumerWidget {
  const CheckoutPaymentSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final checkout = ref.watch(checkoutViewModelProvider);
    final methods = checkout.paymentMethods;
    final selected = checkout.paymentMethod;

    return CheckoutCard(
      title: '03 · Payment method',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (methods == null)
            Text('Payment options appear once your order is priced.', style: AppText.caption)
          else if (methods.isEmpty)
            const NoticeStrip(
              message: 'No payment method is available at the moment, so this order '
                  'cannot be placed. Please try again later or contact FLOREX.',
            )
          else ...[
            for (final method in methods)
              Padding(
                padding: const EdgeInsets.only(bottom: AppDimens.gapMd),
                child: _MethodTile(
                  method: method,
                  isSelected: method == selected,
                  onTap: () => ref.read(checkoutViewModelProvider.notifier).choosePaymentMethod(method),
                ),
              ),
            Text(
              selected == null
                  ? 'Choose how you want to pay.'
                  : selected.isCod
                      ? 'FLOREX confirms every cash on delivery order before preparing it.'
                      : 'FLOREX confirms your order once the payment is verified on the server.',
              style: AppText.micro,
            ),
          ],
        ],
      ),
    );
  }
}

class _MethodTile extends StatelessWidget {
  const _MethodTile({required this.method, required this.isSelected, required this.onTap});

  final PaymentMethod method;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        inMutuallyExclusiveGroup: true,
        checked: isSelected,
        button: true,
        child: Material(
          color: isSelected ? AppColors.blushTint : AppColors.card,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: isSelected ? AppColors.accent : AppColors.line),
            borderRadius: BorderRadius.circular(AppDimens.radiusLg),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(AppDimens.gapMd),
              child: Row(
                children: [
                  Icon(
                    isSelected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                    size: 18,
                    color: isSelected ? AppColors.accent : AppColors.muted,
                  ),
                  const SizedBox(width: AppDimens.gapMd),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(method.label, style: AppText.label.copyWith(color: AppColors.ink)),
                        const SizedBox(height: AppDimens.gapXs),
                        Text(
                          method.isCod
                              ? 'Pay in cash when your flowers are delivered.'
                              : 'UPI, credit or debit card, or net banking — choose in the payment window.',
                          style: AppText.micro,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppDimens.gapSm),
                  Icon(
                    method.isCod ? Icons.payments_outlined : Icons.credit_card_outlined,
                    size: 18,
                    color: AppColors.berry,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}
