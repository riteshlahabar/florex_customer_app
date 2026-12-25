import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/presentation/widgets/async_view.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';

/// A cart with nothing in it yet, and the way to fill it.
class EmptyCart extends StatelessWidget {
  const EmptyCart({super.key});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EmptyBlock(
            icon: Icons.shopping_bag_outlined,
            title: 'Your cart is waiting for flowers',
            message: 'Browse the FLOREX collection and add your favourite '
                'flowers to get started.',
            actionLabel: 'Explore flowers',
            onAction: () => context.go(Routes.shop),
          ),
          const SizedBox(height: 17),
          Row(
            children: [
              Expanded(
                child: _Assurance(
                  icon: Icons.local_florist_outlined,
                  title: 'Fresh flower selection',
                  message: 'Explore bouquets, roses, lilies and more.',
                ),
              ),
              SizedBox(width: 9),
              Expanded(
                child: _Assurance(
                  icon: Icons.schedule_outlined,
                  title: 'Advance pre-booking',
                  message: 'Schedule a preferred future delivery date.',
                ),
              ),
            ],
          ),
        ],
      );
}

class _Assurance extends StatelessWidget {
  const _Assurance({required this.icon, required this.title, required this.message});

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFFAF6F8),
          border: Border.all(color: const Color(0xFFF0E4EA)),
          borderRadius: BorderRadius.circular(AppDimens.radiusSm),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 12, color: AppColors.plum),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    title,
                    style: AppText.micro.copyWith(
                      color: AppColors.plum,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(message, style: AppText.micro),
          ],
        ),
      );
}
