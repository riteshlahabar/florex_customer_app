import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/presentation/widgets/async_view.dart';
import '../../../../core/presentation/widgets/paged_grid.dart';
import '../../../../core/presentation/widgets/section_heading.dart';
import '../../../../core/presentation/widgets/toast.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../app/presentation/router/navigation.dart';
import '../../../auth/presentation/session_view_model.dart';
import '../../domain/app_notification.dart';
import '../notifications_view_model.dart';
import 'notification_preferences_card.dart';
import 'notification_row.dart';

/// The notification centre: order updates, newest first, with mark-as-read
/// and the promotional opt-outs underneath.
class NotificationsTab extends ConsumerWidget {
  const NotificationsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(isSignedInProvider)) {
      return EmptyBlock(
        icon: Icons.notifications_none,
        title: 'Sign in for your updates',
        message: 'Order updates and delivery alerts are tied to your FLOREX account.',
        actionLabel: 'Sign in',
        onAction: () => context.goTo(Routes.signIn),
      );
    }

    final notifications = ref.watch(notificationsViewModelProvider);
    final notifier = ref.read(notificationsViewModelProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PagedGrid<AppNotification>(
          state: notifications,
          onRetry: () => ref.invalidate(notificationsViewModelProvider),
          onLoadMore: notifier.loadMore,
          separator: 9,
          header: (context, page) => Padding(
            padding: const EdgeInsets.only(bottom: 13),
            child: SectionHeading(
              title: 'Recent notifications',
              style: AppText.h3,
              trailingLabel: page.items.any((n) => !n.isRead) ? 'MARK ALL READ' : null,
              onTrailingTap: () async {
                final failure = await notifier.markAllRead();
                if (context.mounted) reportMutation(context, failure);
              },
            ),
          ),
          itemBuilder: (_, notification) => NotificationRow(notification: notification),
          emptyState: const EmptyBlock(
            icon: Icons.notifications_none,
            title: 'Nothing new',
            message: 'Order updates and delivery alerts will appear here.',
          ),
        ),
        const SizedBox(height: AppDimens.gapXl),
        SectionHeading(title: 'What you hear about', style: AppText.h3),
        const SizedBox(height: AppDimens.gapMd),
        const NotificationPreferencesCard(),
        const SizedBox(height: AppDimens.gapMd),
        Text(
          'Order and delivery updates are always sent — they are about something '
          'you asked us to deliver.',
          style: AppText.micro.copyWith(color: AppColors.muted),
        ),
      ],
    );
  }
}
