import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/presentation/widgets/async_view.dart';
import '../../../../core/presentation/widgets/florex_app_bar.dart';
import '../../../../core/presentation/widgets/paged_grid.dart';
import '../../../../core/presentation/widgets/panels.dart';
import '../../../../core/presentation/widgets/search_field.dart';
import '../../../../core/presentation/widgets/section_heading.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../domain/order.dart';
import '../order_view_models.dart';
import '../widgets/order_card.dart';

/// "My Orders": the customer's order history, newest first.
///
/// The search box filters the orders already loaded by reference - the API
/// paginates history rather than searching it, so this narrows what is on
/// screen rather than pretending to query the server.
class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> {
  String _filter = '';

  @override
  Widget build(BuildContext context) {
    final orders = ref.watch(ordersListViewModelProvider);

    return Scaffold(
      appBar: const FlorexTitleBar(title: 'My Orders'),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(ordersListViewModelProvider),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(17, 19, 17, AppDimens.gapXl),
          children: [
            const _OrdersHero(),
            const SizedBox(height: AppDimens.gapLg),
            SearchField(
              hint: 'Search by order reference',
              onChanged: (value) => setState(() => _filter = value.trim().toUpperCase()),
            ),
            const SizedBox(height: AppDimens.gapLg),
            PagedGrid<OrderSummary>(
              state: orders,
              onRetry: () => ref.invalidate(ordersListViewModelProvider),
              onLoadMore: ref.read(ordersListViewModelProvider.notifier).loadMore,
              header: (context, page) => Padding(
                padding: const EdgeInsets.only(bottom: 13),
                child: SectionHeading(
                  title: 'Order history',
                  style: AppText.h3,
                  trailingLabel:
                      '${page.meta.total} ${page.meta.total == 1 ? 'ORDER' : 'ORDERS'}',
                ),
              ),
              itemBuilder: (_, order) => _filter.isEmpty ||
                      order.orderNumber.toUpperCase().contains(_filter)
                  ? OrderCard(order: order)
                  : const SizedBox.shrink(),
              emptyState: EmptyBlock(
                icon: Icons.receipt_long_outlined,
                title: 'No orders yet',
                message: 'When you order flowers they will appear here, with their '
                    'delivery date and payment status.',
                actionLabel: 'Explore flowers',
                onAction: () => context.go(Routes.shop),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrdersHero extends StatelessWidget {
  const _OrdersHero();

  @override
  Widget build(BuildContext context) => TintedPanel(
        color: AppColors.blushTint,
        padding: const EdgeInsets.all(AppDimens.gapLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('YOUR FLOREX ACCOUNT', style: AppText.kickerSmall.copyWith(color: AppColors.accent)),
            const SizedBox(height: AppDimens.gapSm),
            Text('Every order,\nall in one place.', style: AppText.h2),
            const SizedBox(height: AppDimens.gapSm),
            Text(
              'Keep an eye on your flower orders, payment information and '
              'scheduled deliveries.',
              style: AppText.caption,
            ),
          ],
        ),
      );
}
