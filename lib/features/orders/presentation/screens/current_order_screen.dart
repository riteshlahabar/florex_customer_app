import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/presentation/widgets/async_view.dart';
import '../../../../core/presentation/widgets/florex_app_bar.dart';
import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../app/presentation/router/navigation.dart';
import '../../../auth/domain/user.dart';
import '../../../auth/presentation/session_view_model.dart';
import '../../domain/order.dart';
import '../current_orders_view_model.dart';
import '../widgets/active_order_card.dart';

/// The "Current order" tab: every order still on its way, with where it
/// stands. A guest is asked to sign in here rather than being sent away.
class CurrentOrderScreen extends ConsumerWidget {
  const CurrentOrderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionViewModelProvider);

    return Scaffold(
      appBar: const FlorexTitleBar(title: 'Current order'),
      body: AsyncView<User?>(
        value: session,
        onRetry: () => ref.invalidate(sessionViewModelProvider),
        builder: (context, user) => user == null ? const _Guest() : const _ActiveOrders(),
      ),
    );
  }
}

class _ActiveOrders extends ConsumerWidget {
  const _ActiveOrders();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(currentOrdersViewModelProvider);

    return RefreshIndicator(
      onRefresh: () => ref.refresh(currentOrdersViewModelProvider.future),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(AppDimens.gutter, AppDimens.gapLg, AppDimens.gutter, AppDimens.gapXl),
        children: [
          AsyncView<List<OrderSummary>>(
            value: orders,
            onRetry: () => ref.invalidate(currentOrdersViewModelProvider),
            builder: (context, list) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Heading(count: list.length),
                const SizedBox(height: AppDimens.gapLg),
                if (list.isEmpty)
                  EmptyBlock(
                    icon: Icons.local_shipping_outlined,
                    title: 'No orders on the way',
                    message: 'When you book flowers, you can follow them here from '
                        'confirmation to your doorstep.',
                    actionLabel: 'Shop flowers',
                    onAction: () => context.go(Routes.shop),
                  )
                else
                  for (final order in list)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppDimens.gapLg),
                      child: ActiveOrderCard(order: order),
                    ),
                const SizedBox(height: AppDimens.gapMd),
                SecondaryButton(
                  label: 'View order history',
                  icon: Icons.receipt_long_outlined,
                  onPressed: () => context.goTo(Routes.orders),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('TRACK YOUR FLOWERS', style: AppText.kickerSmall.copyWith(color: AppColors.accent)),
          const SizedBox(height: AppDimens.gapSm),
          Text(count > 1 ? 'Current orders' : 'Current order', style: AppText.h2),
          const SizedBox(height: 6),
          Text(
            count == 0
                ? 'Nothing on its way right now.'
                : '$count ${count == 1 ? 'order is' : 'orders are'} on the way. Pull down to refresh.',
            style: AppText.caption,
          ),
        ],
      );
}

class _Guest extends StatelessWidget {
  const _Guest();

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(AppDimens.gutter),
        children: [
          const _Heading(count: 0),
          const SizedBox(height: AppDimens.gapLg),
          EmptyBlock(
            icon: Icons.lock_outline,
            title: 'Sign in to track your order',
            message: 'Your orders are kept with your FLOREX profile. Sign in with your '
                'mobile number and we will send you a one-time code on WhatsApp.',
            actionLabel: 'Sign in',
            onAction: () => context.goTo(Routes.signIn),
          ),
        ],
      );
}
