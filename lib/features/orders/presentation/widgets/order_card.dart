import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/badges.dart';
import '../../../../core/presentation/widgets/panels.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../app/presentation/router/navigation.dart';
import '../../domain/order.dart';

/// One row of order history: reference, status, the four facts the design
/// shows in a grid, and the way into the order.
class OrderCard extends StatelessWidget {
  const OrderCard({required this.order, super.key});

  final OrderSummary order;

  @override
  Widget build(BuildContext context) => FlorexCard(
        padding: EdgeInsets.zero,
        radius: 14,
        onTap: () => context.goTo(Routes.orderOf(order.orderNumber)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(15, 14, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('ORDER REFERENCE', style: AppText.nano.copyWith(letterSpacing: 1.1)),
                        const SizedBox(height: 4),
                        Text(order.orderNumber, style: AppText.h5.copyWith(fontSize: 15)),
                      ],
                    ),
                  ),
                  StatusPill.forOrderStatus(order.status, label: order.statusLabel),
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _Fact(
                          label: 'ORDER DATE',
                          value: order.placedOn?.display ?? '—',
                        ),
                      ),
                      Expanded(
                        child: _Fact(
                          label: 'DELIVERY DATE',
                          value: order.deliveryDate?.display ?? 'To be scheduled',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimens.gapMd),
                  Row(
                    children: [
                      Expanded(
                        child: _Fact(
                          label: 'ITEMS',
                          value: '${order.itemCount} ${order.itemCount == 1 ? 'item' : 'items'}',
                        ),
                      ),
                      Expanded(
                        child: _Fact(label: 'ORDER TOTAL', value: order.total.display),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(15, 11, 15, 11),
              decoration: const BoxDecoration(
                color: AppColors.blushTint,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(13)),
              ),
              child: Row(
                children: [
                  Text(
                    'VIEW ORDER DETAILS',
                    style: AppText.nano.copyWith(color: AppColors.plum, letterSpacing: 0.8),
                  ),
                  const SizedBox(width: 5),
                  const Icon(Icons.chevron_right, size: 14, color: AppColors.plum),
                ],
              ),
            ),
          ],
        ),
      );
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppText.nano.copyWith(fontSize: 7, letterSpacing: 1)),
          const SizedBox(height: 3),
          Text(
            value,
            style: AppText.caption.copyWith(color: AppColors.ink, fontWeight: FontWeight.w700),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      );
}
