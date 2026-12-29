import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/presentation/async_value_x.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_dimens.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../auth/presentation/session_view_model.dart';
import '../../../../content/presentation/content_providers.dart';
import '../../../../notifications/presentation/notifications_view_model.dart';
import '../../app_providers.dart';
import '../../router/app_routes.dart';
import '../../router/navigation.dart';
import 'drawer_menu_item.dart';
import 'drawer_profile_header.dart';

/// The app menu, opened from the menu button in every tab's header.
///
/// It holds everything that used to sit under the Account tab. Each entry
/// closes the drawer first and then navigates, so Back from the screen it
/// opens returns to the tab the customer was on.
class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  /// Closes the drawer, then goes to [location] (switching tab or pushing).
  void _open(BuildContext context, String location) {
    final router = GoRouter.of(context);
    Scaffold.of(context).closeEndDrawer();
    router.goTo(location);
  }

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final router = GoRouter.of(context);
    final scaffold = Scaffold.of(context);
    final session = ref.read(sessionViewModelProvider.notifier);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('Your cart is saved to your account and will be back when you sign in again.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Stay signed in')),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Sign out')),
        ],
      ),
    );
    if (confirmed != true) return;

    scaffold.closeEndDrawer();
    await session.signOut();
    router.go(Routes.home);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionViewModelProvider).value;
    final unread = user == null ? 0 : ref.watch(unreadCountProvider).currentValue ?? 0;

    return Drawer(
      backgroundColor: AppColors.paper,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DrawerProfileHeader(
            user: user,
            brandName: ref.watch(bootstrapProvider).value?.brandName,
            onSignIn: () => _open(context, Routes.signIn),
          ),
          Expanded(
            child: ListView(
              // Clear of the phone's own navigation bar, or the last entry sits under it.
              padding: EdgeInsets.only(
                top: AppDimens.gapMd,
                bottom: AppDimens.gapMd + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                const _GroupLabel('MY ORDERS'),
                DrawerMenuItem(
                  icon: Icons.local_shipping_outlined,
                  title: 'Current order',
                  onTap: () => _open(context, Routes.currentOrder),
                ),
                DrawerMenuItem(
                  icon: Icons.receipt_long_outlined,
                  title: 'Order history',
                  onTap: () => _open(context, Routes.orders),
                ),
                const _GroupLabel('MY PROFILE'),
                DrawerMenuItem(
                  icon: Icons.person_outline,
                  title: 'Profile',
                  onTap: () => _open(context, Routes.profile),
                ),
                if (user != null)
                  DrawerMenuItem(
                    icon: Icons.verified_user_outlined,
                    title: 'Account status',
                    onTap: () => _open(context, Routes.approval),
                  ),
                DrawerMenuItem(
                  icon: Icons.location_on_outlined,
                  title: 'Saved addresses',
                  onTap: () => _open(context, Routes.addresses),
                ),
                DrawerMenuItem(
                  icon: Icons.favorite_border,
                  title: 'Wishlist',
                  onTap: () => _open(context, Routes.wishlist),
                ),
                DrawerMenuItem(
                  icon: Icons.notifications_none,
                  title: 'Notifications',
                  badge: unread,
                  onTap: () => _open(context, Routes.notifications),
                ),
                const _GroupLabel('SUPPORT'),
                DrawerMenuItem(
                  icon: Icons.help_outline,
                  title: 'Help & support',
                  onTap: () => _open(context, Routes.help),
                ),
                for (final link in ref.watch(policyLinksProvider).value ?? const <PolicyLink>[])
                  DrawerMenuItem(
                    icon: Icons.description_outlined,
                    title: link.label,
                    onTap: () => _open(context, link.route),
                  ),
                if (user != null) ...[
                  const Divider(height: AppDimens.gapXl, indent: AppDimens.gutter, endIndent: AppDimens.gutter),
                  DrawerMenuItem(
                    icon: Icons.logout,
                    title: 'Sign out',
                    color: AppColors.danger,
                    onTap: () => _signOut(context, ref),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(AppDimens.gutter, AppDimens.gapMd, AppDimens.gutter, AppDimens.gapXs),
        child: Text(label, style: AppText.nano.copyWith(letterSpacing: 1.3, color: AppColors.faint)),
      );
}
