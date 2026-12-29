import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/price_line.dart';
import '../../../../core/presentation/widgets/quantity_note.dart';
import '../../../../core/presentation/widgets/quantity_stepper.dart';
import '../../../../core/presentation/widgets/remote_image.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../app/presentation/router/navigation.dart';
import '../../domain/cart.dart';

/// One cart line: photo, name, price, quantity stepper, and a remove cross.
///
/// A line the server marked unavailable, or whose price moved since it was
/// added, says so inline - the customer finds out here, not at payment.
class CartLineTile extends StatelessWidget {
  const CartLineTile({
    required this.line,
    required this.onQuantityChanged,
    required this.onRemove,
    this.isBusy = false,
    super.key,
  });

  final CartLine line;
  final ValueChanged<int> onQuantityChanged;
  final VoidCallback onRemove;
  final bool isBusy;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.card,
          border: Border.all(color: const Color(0xFFF0E4EA)),
          borderRadius: BorderRadius.circular(AppDimens.radiusSm),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 11, 7, 11),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: line.productSlug == null
                    ? null
                    : () => context.goTo(Routes.productOf(line.productSlug!)),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppDimens.radiusXs),
                  child: SizedBox(
                    width: 94,
                    height: 102,
                    child: RemoteImage(url: line.image, semanticLabel: line.productName),
                  ),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(child: _Details(line: line, onQuantityChanged: onQuantityChanged, isBusy: isBusy)),
              IconButton(
                onPressed: isBusy ? null : onRemove,
                icon: const Icon(Icons.close, size: 17),
                color: const Color(0xFFA99AA2),
                tooltip: 'Remove from cart',
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ),
      );
}

class _Details extends StatelessWidget {
  const _Details({required this.line, required this.onQuantityChanged, required this.isBusy});

  final CartLine line;
  final ValueChanged<int> onQuantityChanged;
  final bool isBusy;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (line.variantName case final String variant)
            Text(
              variant.toUpperCase(),
              style: AppText.nano.copyWith(color: AppColors.accent, letterSpacing: 0.7),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          const SizedBox(height: 5),
          Text(
            line.productName ?? 'Flower',
            style: AppText.h5,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppDimens.gapSm),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            children: [
              UnitPriceText(
                price: line.unitPrice,
                unit: line.unit,
                style: AppText.caption.copyWith(color: AppColors.plum, fontWeight: FontWeight.w700),
              ),
              // The line total only says something new once there is more
              // than one of an item.
              Text(
                [line.unit.quantity(line.quantity), if (line.quantity > 1) line.lineTotal.display].join(' · '),
                style: AppText.micro,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
          const SizedBox(height: 9),
          QuantityStepper(
            quantity: line.quantity,
            onChanged: onQuantityChanged,
            rule: line.quantityRule,
            canIncrease: line.isInStock,
            isBusy: isBusy,
          ),
          QuantityNote(rule: line.quantityRule, unit: line.unit, stemsPerPack: line.stemsPerPack),
          if (line.priceChanged && line.currentUnitPrice != null)
            _Flag(
              'Price is now ${line.unit.price(line.currentUnitPrice!)}; the new price applies at checkout.',
              colour: AppColors.amberInk,
            ),
          if (!line.isAvailable)
            const _Flag(
              'Not available for delivery right now — remove it to continue.',
              colour: AppColors.danger,
            )
          else if (!line.isInStock)
            const _Flag(
              'Out of Stock — remove it to continue.',
              colour: AppColors.danger,
            )
          else if (!line.isQuantityAllowed)
            const _Flag('Please change this quantity before checkout.', colour: AppColors.danger),
        ],
      );
}

class _Flag extends StatelessWidget {
  const _Flag(this.message, {required this.colour});

  final String message;
  final Color colour;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 7),
        child: Text(
          message,
          style: AppText.micro.copyWith(color: colour, fontWeight: FontWeight.w700),
        ),
      );
}
