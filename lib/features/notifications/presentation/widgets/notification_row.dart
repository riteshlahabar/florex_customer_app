import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/presentation/widgets/toast.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../app/presentation/router/navigation.dart';
import '../../domain/app_notification.dart';
import '../notifications_view_model.dart';

/// One notification. Tapping it marks it read and follows its deep link.
class NotificationRow extends ConsumerWidget {
  const NotificationRow({required this.notification, super.key});

  final AppNotification notification;

  /// The notification's `action` is server data: only shapes this app knows
  /// are followed, and an order number is checked before it reaches a URL.
  String? get _target {
    final action = notification.action;
    final number = action['order_number'];
    return switch (action['type']) {
      'order' when number is String && RegExp(r'^[A-Za-z0-9-]{3,40}$').hasMatch(number) =>
        Routes.orderOf(number),
      'orders' => Routes.orders,
      'wishlist' => Routes.wishlist,
      'cart' => Routes.cart,
      'shop' || 'products' => Routes.shop,
      _ => null,
    };
  }

  IconData get _icon => switch (notification.event) {
        final String event when event.startsWith('order') => Icons.receipt_long_outlined,
        'delivery' || 'delivery_scheduled' => Icons.local_shipping_outlined,
        'payment' || 'payment_received' => Icons.payments_outlined,
        'promotion' => Icons.local_offer_outlined,
        _ => Icons.local_florist_outlined,
      };

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    if (!notification.isRead) {
      final failure =
          await ref.read(notificationsViewModelProvider.notifier).markRead(notification.id);
      if (context.mounted && failure != null) showFailureToast(context, failure);
    }
    final target = _target;
    if (target != null && context.mounted) context.goTo(target);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => InkWell(
        onTap: () => _open(context, ref),
        borderRadius: BorderRadius.circular(AppDimens.radiusLg),
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: notification.isRead ? AppColors.card : AppColors.blushTint,
            border: Border.all(
              color: notification.isRead ? AppColors.line : AppColors.rose,
            ),
            borderRadius: BorderRadius.circular(AppDimens.radiusLg),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: notification.isRead ? AppColors.blushTint : AppColors.card,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(_icon, size: 16, color: AppColors.berry),
              ),
              const SizedBox(width: AppDimens.gapMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            style: AppText.caption.copyWith(
                              color: AppColors.plum,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 2,
                          ),
                        ),
                        if (notification.createdAt case final at?)
                          Text(at.display, style: AppText.micro.copyWith(fontSize: 8)),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(notification.body, style: AppText.micro),
                  ],
                ),
              ),
              if (!notification.isRead)
                Container(
                  width: 7,
                  height: 7,
                  margin: const EdgeInsets.only(left: 8, top: 5),
                  decoration: const BoxDecoration(
                    color: AppColors.accent,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      );
}
