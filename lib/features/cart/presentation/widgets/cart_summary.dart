import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/price_line.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/cart.dart';

/// "Order Summary": the server's totals, exactly as it sent them.
///
/// Nothing here adds up a figure. The cart is priced without a delivery PIN,
/// so the server sends a delivery charge of zero until checkout quotes the
/// real one for the chosen address. A zero is therefore "not known yet", not
/// "free": the row says it is calculated at checkout and the total is
/// labelled as before delivery, never as the final bill.
class CartSummary extends StatelessWidget {
  const CartSummary({
    required this.cart,
    this.footer,
    super.key,
  });

  final Cart cart;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final totals = cart.totals;
    final hasDeliveryQuote = !totals.deliveryCharge.isZero;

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
          Text('Order Summary', style: AppText.h4),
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
              label: hasDeliveryQuote ? 'Estimated total' : 'Total before delivery',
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
