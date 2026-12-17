import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/price_line.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/cart.dart';

/// "Order Summary": the server's totals, exactly as it sent them.
///
/// Nothing here adds up a figure. The delivery charge only appears once a PIN
/// code has been checked, because until then the server has not quoted one.
class CartSummary extends StatelessWidget {
  const CartSummary({
    required this.cart,
    required this.hasDeliveryQuote,
    this.footer,
    super.key,
  });

  final Cart cart;
  final bool hasDeliveryQuote;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final totals = cart.totals;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: const Color(0xFFF0E4EA)),
        borderRadius: BorderRadius.circular(AppDimens.radiusSm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Order Summary', style: AppText.h4.copyWith(fontSize: 18)),
          const SizedBox(height: 13),
          TotalRow(label: 'Subtotal', value: totals.subtotal.display),
          if (!totals.discount.isZero)
            TotalRow(
              label: cart.couponCode == null ? 'Discount' : 'Discount (${cart.couponCode})',
              value: '− ${totals.discount.display}',
              isCredit: true,
              note: cart.couponDescription,
            ),
          TotalRow(
            label: 'Delivery charges',
            value: hasDeliveryQuote ? totals.deliveryCharge.display : 'Calculated at checkout',
          ),
          if (!totals.tax.isZero) TotalRow(label: 'Taxes', value: totals.tax.display),
          const Padding(
            padding: EdgeInsets.only(top: 13),
            child: Divider(),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: TotalRow(
              label: hasDeliveryQuote ? 'Total' : 'Estimated total',
              value: totals.total.display,
              isEmphasised: true,
            ),
          ),
          if (!totals.discount.isZero) ...[
            const SizedBox(height: 11),
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F9F0),
                borderRadius: BorderRadius.circular(AppDimens.radiusXs),
              ),
              child: Text(
                'You save ${totals.discount.display} on these items',
                style: AppText.micro.copyWith(color: AppColors.green, fontWeight: FontWeight.w700),
              ),
            ),
          ],
          if (footer case final Widget widget) ...[
            const SizedBox(height: 13),
            widget,
          ],
        ],
      ),
    );
  }
}
