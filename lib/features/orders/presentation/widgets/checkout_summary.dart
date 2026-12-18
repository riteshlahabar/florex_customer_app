import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/async_view.dart';
import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/presentation/widgets/price_line.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/order_parts.dart';
import '../../domain/payment_method.dart';
import '../checkout_view_model.dart';

/// The priced order and the button that places it.
class CheckoutSummary extends StatelessWidget {
  const CheckoutSummary({
    required this.quote,
    required this.isBusy,
    required this.step,
    required this.paymentMethod,
    required this.onRetry,
    required this.onPlace,
    this.failureNotice,
    super.key,
  });

  final OrderQuote? quote;
  final bool isBusy;
  final CheckoutStep step;

  /// Null until one is chosen, which keeps the order button off.
  final PaymentMethod? paymentMethod;
  final VoidCallback onRetry;
  final VoidCallback onPlace;

  /// Why the last quote or placement failed, shown just above the button.
  final Widget? failureNotice;

  @override
  Widget build(BuildContext context) {
    final quote = this.quote;
    if (quote == null) {
      return step == CheckoutStep.quoting
          ? const LoadingBlock(height: 140)
          : Column(
              children: [
                ?failureNotice,
                Text(
                  'We could not price this order. Please try again.',
                  style: AppText.caption,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppDimens.gapMd),
                SecondaryButton(
                  label: 'Get a price',
                  height: AppDimens.buttonHeightSm,
                  onPressed: onRetry,
                ),
              ],
            );
    }

    final totals = quote.totals;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final line in quote.lines) _QuoteLine(line: line),
        const SizedBox(height: AppDimens.gapSm),
        TotalRow(label: 'Subtotal', value: totals.subtotal.display),
        if (!totals.discount.isZero)
          TotalRow(
            label: 'Coupon discount',
            value: '− ${totals.discount.display}',
            isCredit: true,
          ),
        TotalRow(label: 'Delivery charges', value: totals.deliveryCharge.display),
        if (!totals.tax.isZero) TotalRow(label: 'Taxes', value: totals.tax.display),
        const Divider(height: 20),
        TotalRow(label: 'Total payable', value: totals.total.display, isEmphasised: true),
        const SizedBox(height: AppDimens.gapMd),
        ?failureNotice,
        PrimaryButton(
          label: paymentMethod?.isCod ?? true
              ? 'Place order · ${totals.total.display}'
              : 'Place order & pay ${totals.total.display}',
          height: 50,
          isBusy: isBusy,
          onPressed: step == CheckoutStep.quoted && paymentMethod != null ? onPlace : null,
        ),
        const SizedBox(height: AppDimens.gapMd),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.lock_outline, size: 11, color: AppColors.muted),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                ['Secure checkout', ?paymentMethod?.label].join(' · '),
                style: AppText.micro,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _QuoteLine extends StatelessWidget {
  const _QuoteLine({required this.line});

  final OrderLine line;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppDimens.gapMd),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    line.productName,
                    style: AppText.caption.copyWith(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    [
                      if (line.variantName case final String variant) variant,
                      line.unit.quantity(line.quantity),
                      line.unit.price(line.unitPrice),
                    ].join(' · '),
                    style: AppText.micro,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppDimens.gapSm),
            Text(line.lineTotal.display, style: AppText.label.copyWith(color: AppColors.plum)),
          ],
        ),
      );
}
