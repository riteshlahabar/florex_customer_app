import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/badges.dart';
import '../../../../core/presentation/widgets/panels.dart';
import '../../../../core/presentation/widgets/price_line.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../app/presentation/router/navigation.dart';
import '../../domain/order.dart';
import '../../domain/order_progress.dart';
import 'active_order_parts.dart';
import 'order_progress_stepper.dart';

/// One order on its way: reference and status, the progress rail, the
/// latest update, delivery and payment, the flowers and the total. Tapping
/// it opens the full order details.
class ActiveOrderCard extends StatelessWidget {
  const ActiveOrderCard({required this.order, super.key});

  final OrderSummary order;


  @override
  Widget build(BuildContext context) => FlorexCard(
        padding: EdgeInsets.zero,
        radius: 16,
        onTap: () => context.goTo(Routes.orderOf(order.orderNumber)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(order: order),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, AppDimens.gapLg, 10, AppDimens.gapMd),
              child: OrderProgressStepper(stage: OrderStage.of(order.status)),
            ),
            if (order.timeline.lastOrNull case final TrackingEntry latest)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 15),
                child: LatestUpdate(entry: latest),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(15, AppDimens.gapMd, 15, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: OrderFact(
                      icon: Icons.event_outlined,
                      label: 'DELIVERY',
                      value: order.deliveryDate?.display ?? 'To be scheduled',
                      note: order.slotLabel,
                    ),
                  ),
                  const SizedBox(width: AppDimens.gapSm),
                  Expanded(
                    child: OrderFact(
                      icon: Icons.account_balance_wallet_outlined,
                      label: 'PAYMENT',
                      value: order.payment.statusLabel,
                      note: order.payment.methodLabel,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(15, AppDimens.gapLg, 15, AppDimens.gapSm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('FLOWERS IN THIS ORDER', style: AppText.nano.copyWith(letterSpacing: 1.1)),
                  const SizedBox(height: AppDimens.gapSm),
                  for (final line in order.lines) OrderLineRow(line: line),
                  const Divider(height: 18),
                  TotalRow(label: 'Total', value: order.total.display, isEmphasised: true),
                ],
              ),
            ),
            const _Footer(),
          ],
        ),
      );
}

class _Header extends StatelessWidget {
  const _Header({required this.order});

  final OrderSummary order;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(15, 14, 12, 13),
        decoration: const BoxDecoration(
          gradient: LinearGradient(colors: [AppColors.blushStrong, AppColors.blushTint]),
          borderRadius: BorderRadius.vertical(top: Radius.circular(15)),
        ),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppDimens.gapSm,
          runSpacing: AppDimens.gapSm,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ORDER ${order.orderNumber}', style: AppText.h5.copyWith(color: AppColors.plum)),
                if (order.placedOn case final placed?) ...[
                  const SizedBox(height: 3),
                  Text('Placed on ${placed.display}', style: AppText.micro),
                ],
              ],
            ),
            StatusPill.forOrderStatus(order.status, label: order.statusLabel),
          ],
        ),
      );
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(15, 11, 15, 11),
        decoration: const BoxDecoration(
          color: AppColors.blushTint,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(15)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('VIEW ORDER DETAILS', style: AppText.nano.copyWith(color: AppColors.plum, letterSpacing: 0.8)),
            const SizedBox(width: 5),
            const Icon(Icons.chevron_right, size: 14, color: AppColors.plum),
          ],
        ),
      );
}
