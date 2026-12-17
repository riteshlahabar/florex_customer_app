import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/presentation/widgets/async_view.dart';
import '../../../../core/presentation/widgets/florex_app_bar.dart';
import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/presentation/widgets/panels.dart';
import '../../../../core/presentation/widgets/section_heading.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../app/presentation/router/navigation.dart';
import '../../../notifications/presentation/notifications_view_model.dart';
import '../../../orders/presentation/order_view_models.dart';
import '../../../orders/presentation/widgets/order_card.dart';
import '../../domain/user.dart';
import '../session_view_model.dart';
import '../widgets/account_shortcuts.dart';
import '../widgets/profile_hero.dart';

/// "My Account": who is signed in, the shortcuts into the account, the most
/// recent order, and the way out.
class AccountDashboardScreen extends ConsumerWidget {
  const AccountDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionViewModelProvider);

    return Scaffold(
      appBar: FlorexAppBar(
        onLogoTap: () => context.go(Routes.home),
        actions: [
          TextButton(
            onPressed: () => context.goTo(Routes.help),
            child: Text('Help', style: AppText.link.copyWith(fontSize: 11)),
          ),
        ],
      ),
      body: AsyncView<User?>(
        value: session,
        onRetry: () => ref.invalidate(sessionViewModelProvider),
        builder: (context, user) => user == null ? const _GuestAccount() : _SignedIn(user: user),
      ),
    );
  }
}

class _SignedIn extends ConsumerWidget {
  const _SignedIn({required this.user});

  final User user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(unreadCountProvider).value ?? 0;
    final recent = ref.watch(ordersListViewModelProvider).value?.items.firstOrNull;

    return ListView(
      padding: const EdgeInsets.fromLTRB(AppDimens.gutter, AppDimens.gapLg, AppDimens.gutter, AppDimens.gapXl),
      children: [
        const PageHeading(
          kicker: 'Your FLOREX space',
          title: 'My Account',
          intro: 'Everything you need to manage your flowers, orders and details.',
        ),
        ProfileHero(user: user),
        const SizedBox(height: AppDimens.gapXl),
        SectionHeading(title: 'Account shortcuts', style: AppText.h3),
        const SizedBox(height: AppDimens.gapMd),
        AccountShortcuts(unreadNotifications: unread),
        const SizedBox(height: AppDimens.gapXl),
        SectionHeading(
          title: 'Recent order',
          style: AppText.h3,
          trailingLabel: 'VIEW ALL',
          onTrailingTap: () => context.goTo(Routes.orders),
        ),
        const SizedBox(height: AppDimens.gapMd),
        if (recent == null)
          const EmptyBlock(
            icon: Icons.receipt_long_outlined,
            title: 'No orders yet',
            message: 'Your most recent order will show up here.',
          )
        else
          OrderCard(order: recent),
        const SizedBox(height: AppDimens.gapXl),
        _HelpStrip(onTap: () => context.goTo(Routes.help)),
        const SizedBox(height: AppDimens.gapLg),
        _SignOutButton(),
      ],
    );
  }
}

class _SignOutButton extends ConsumerStatefulWidget {
  @override
  ConsumerState<_SignOutButton> createState() => _SignOutButtonState();
}

class _SignOutButtonState extends ConsumerState<_SignOutButton> {
  bool _isBusy = false;

  Future<void> _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('Your cart stays on this device. You can sign in again any time.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Stay signed in')),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Sign out')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isBusy = true);
    await ref.read(sessionViewModelProvider.notifier).signOut();
    if (!mounted) return;
    setState(() => _isBusy = false);
    context.go(Routes.home);
  }

  @override
  Widget build(BuildContext context) =>
      SecondaryButton(label: 'Sign out', icon: Icons.logout, isBusy: _isBusy, onPressed: _signOut);
}

class _HelpStrip extends StatelessWidget {
  const _HelpStrip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: TintedPanel(
      color: AppColors.blushTint,
      padding: const EdgeInsets.all(15),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: AppColors.card, shape: BoxShape.circle),
            child: const Icon(Icons.mail_outline, size: 17, color: AppColors.berry),
          ),
          const SizedBox(width: AppDimens.gapMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Need a little help?',
                  style: AppText.caption.copyWith(color: AppColors.plum, fontSize: 12, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 3),
                Text('Our customer care team is here for you', style: AppText.micro),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, size: 18, color: AppColors.plum),
        ],
      ),
    ),
  );
}

class _GuestAccount extends StatelessWidget {
  const _GuestAccount();

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(AppDimens.gutter),
    children: [
      const PageHeading(
        kicker: 'Your FLOREX space',
        title: 'My Account',
        intro: 'Sign in to see your orders, addresses and saved flowers.',
      ),
      EmptyBlock(
        icon: Icons.person_outline,
        title: 'You are browsing as a guest',
        message:
            'Sign in with your email address and we will send you a '
            'one-time code. No password to remember.',
        actionLabel: 'Sign in',
        onAction: () => context.goTo(Routes.signIn),
      ),
      const SizedBox(height: AppDimens.gapLg),
      SecondaryButton(label: 'Get help', onPressed: () => context.goTo(Routes.help)),
    ],
  );
}
