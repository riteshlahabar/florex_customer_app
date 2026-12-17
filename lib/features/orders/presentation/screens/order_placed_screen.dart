import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/presentation/widgets/async_view.dart';
import '../../../../core/presentation/widgets/badges.dart';
import '../../../../core/presentation/widgets/florex_app_bar.dart';
import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/presentation/widgets/panels.dart';
import '../../../../core/presentation/widgets/price_line.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../domain/order.dart';
import '../order_view_models.dart';

/// "Order placed with love": the confirmation screen.
///
/// It reads the order back from the server rather than trusting what the app
/// just sent, and it shows the real payment state. An order awaiting
/// confirmation is never worded as confirmed (business rule 5).
class OrderPlacedScreen extends ConsumerWidget {
  const OrderPlacedScreen({required this.orderNumber, super.key});

  final String orderNumber;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tracking = ref.watch(orderDetailViewModelProvider(orderNumber));

    return Scaffold(
      appBar: FlorexAppBar(
        onLogoTap: () => context.go(Routes.home),
        actions: [
          TextButton(
            onPressed: () => context.go(Routes.orders),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('My Orders', style: AppText.link.copyWith(fontSize: 11)),
                const SizedBox(width: 4),
                const Icon(Icons.north_east, size: 11, color: AppColors.plum),
              ],
            ),
          ),
        ],
      ),
      body: AsyncView<OrderTracking>(
        value: tracking,
        onRetry: () => ref.invalidate(orderDetailViewModelProvider(orderNumber)),
        builder: (context, data) => _Body(order: data.order),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(AppDimens.gutter, 0, AppDimens.gutter, AppDimens.gapXxl),
        children: [
          const _SuccessHero(),
          const SizedBox(height: AppDimens.gapXl),
          _OrderCard(order: order),
          const SizedBox(height: AppDimens.gapXl),
          Text('Delivery details', style: AppText.h3),
          const SizedBox(height: AppDimens.gapMd),
          _DeliveryCard(order: order),
          const SizedBox(height: AppDimens.gapXl),
          const _WhatNext(),
          const SizedBox(height: AppDimens.gapXl),
          PrimaryButton(
            label: 'View my orders',
            icon: Icons.receipt_long_outlined,
            onPressed: () => context.go(Routes.orders),
          ),
          const SizedBox(height: AppDimens.gapSm),
          SecondaryButton(
            label: 'Continue shopping',
            onPressed: () => context.go(Routes.shop),
          ),
        ],
      );
}

/// "Order placed", never "order confirmed".
///
/// An order is confirmed by FLOREX after the payment is verified on the
/// server, so this screen says only what is true the moment it appears - the
/// order exists. Its real state is the status pill below (business rule 5).
class _SuccessHero extends StatelessWidget {
  const _SuccessHero();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(AppDimens.gapLg, AppDimens.gapXxl, AppDimens.gapLg, AppDimens.gapXl),
        child: Column(
          children: [
            Text(
              'A LITTLE JOY IS ON ITS WAY',
              style: AppText.kicker,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppDimens.gapLg),
            Container(
              width: 62,
              height: 62,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppColors.blush,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check, size: 30, color: AppColors.plum),
            ),
            const SizedBox(height: AppDimens.gapLg),
            Text(
              'Order placed\nwith love!',
              style: AppText.h1,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppDimens.gapMd),
            Text(
              'Thank you for choosing FLOREX. Your flowers are one step closer '
              'to making someone smile.',
              style: AppText.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) => FlorexCard(
        padding: EdgeInsets.zero,
        radius: 14,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(AppDimens.gapLg),
              color: AppColors.blushTint,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('ORDER REFERENCE', style: AppText.nano.copyWith(letterSpacing: 1.1)),
                        const SizedBox(height: 5),
                        Text(order.orderNumber, style: AppText.h4.copyWith(fontSize: 18)),
                      ],
                    ),
                  ),
                  StatusPill.forOrderStatus(order.status, label: order.statusLabel),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppDimens.gapLg),
              child: Column(
                children: [
                  if (order.placedOn case final date?)
                    TotalRow(label: 'Order date', value: date.display),
                  TotalRow(label: 'Payment', value: 'Online prepaid'),
                  TotalRow(
                    label: 'Payment status',
                    value: order.paymentStatus.isEmpty ? '—' : order.paymentStatus,
                  ),
                  TotalRow(
                    label: 'Order total',
                    value: order.totals.total.display,
                    isEmphasised: true,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

class _DeliveryCard extends StatelessWidget {
  const _DeliveryCard({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) => TintedPanel(
        color: AppColors.blush,
        padding: const EdgeInsets.all(AppDimens.gapLg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.local_florist_outlined, size: 23, color: AppColors.berry),
            const SizedBox(width: AppDimens.gapMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('SCHEDULED DELIVERY', style: AppText.nano.copyWith(letterSpacing: 1.1)),
                  const SizedBox(height: 5),
                  Text(
                    [
                      order.deliveryDate?.display,
                      order.slotLabel,
                    ].nonNulls.join(' · '),
                    style: AppText.caption.copyWith(
                      color: AppColors.plum,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Delivering to ${order.recipientName}, ${order.pincode}. '
                    'Advance booking only, subject to slot confirmation.',
                    style: AppText.micro,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

class _WhatNext extends StatelessWidget {
  const _WhatNext();

  static const _steps = [
    'Payment verification by FLOREX',
    'Order preparation and confirmation',
    'Delivery in your selected time slot',
  ];

  @override
  Widget build(BuildContext context) => FlorexCard(
        padding: const EdgeInsets.all(AppDimens.gapLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('What happens next?', style: AppText.h4.copyWith(fontSize: 17)),
            const SizedBox(height: AppDimens.gapMd),
            for (final step in _steps)
              Padding(
                padding: const EdgeInsets.only(bottom: AppDimens.gapSm),
                child: Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppColors.accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: AppDimens.gapMd),
                    Expanded(child: Text(step, style: AppText.caption)),
                  ],
                ),
              ),
          ],
        ),
      );
}
