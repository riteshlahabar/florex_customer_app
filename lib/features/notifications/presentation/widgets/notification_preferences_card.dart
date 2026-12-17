import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/presentation/widgets/async_view.dart';
import '../../../../core/presentation/widgets/panels.dart';
import '../../../../core/presentation/widgets/toast.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/app_notification.dart';
import '../notifications_view_model.dart';

/// The promotional opt-outs. Order and delivery messages are not optional, so
/// only the promotional switches are offered here.
class NotificationPreferencesCard extends ConsumerWidget {
  const NotificationPreferencesCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferences = ref.watch(notificationPreferencesViewModelProvider);
    final notifier = ref.read(notificationPreferencesViewModelProvider.notifier);

    return FlorexCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: AsyncView<NotificationPreferences>(
        value: preferences,
        onRetry: () => ref.invalidate(notificationPreferencesViewModelProvider),
        skeleton: const LoadingBlock(height: 96),
        builder: (context, current) => Column(
          children: [
            _Toggle(
              title: 'Offers and new flowers by push',
              subtitle: 'Seasonal collections and occasional offers.',
              value: current.promotionalPush,
              onChanged: (value) async {
                final failure = await notifier.save(promotionalPush: value);
                if (context.mounted) reportMutation(context, failure);
              },
            ),
            const Divider(height: 1),
            _Toggle(
              title: 'Offers and new flowers by email',
              subtitle: 'The same, in your inbox.',
              value: current.promotionalEmail,
              onChanged: (value) async {
                final failure = await notifier.save(promotionalEmail: value);
                if (context.mounted) reportMutation(context, failure);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    /*
     | The switch needs a Material of its own. FlorexCard paints its white
     | background with a DecoratedBox, and a SwitchListTile draws its ink and
     | its selected background on the nearest Material ancestor - without this
     | that is the Scaffold, behind the card, so a tap gave no visible
     | feedback at all, and the framework asserted in debug.
     */
    return Material(
      type: MaterialType.transparency,
      child: SwitchListTile.adaptive(
        value: value,
        onChanged: onChanged,
        contentPadding: EdgeInsets.zero,
        title: Text(
          title,
          style: AppText.caption.copyWith(color: AppColors.ink, fontWeight: FontWeight.w700),
        ),
        subtitle: Text(subtitle, style: AppText.micro),
      ),
    );
  }
}
