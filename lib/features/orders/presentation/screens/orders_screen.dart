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

/// "Order history": every order the customer has placed, newest first.
///
/// The search box searches every order by its number on the server (`?q=`),
/// not only the pages already loaded; the view-model debounces the typing.
class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(ordersListViewModelProvider);
    final term = ref.watch(orderSearchViewModelProvider);

    return Scaffold(
      appBar: const FlorexTitleBar(title: 'Order history'),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(ordersListViewModelProvider),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(17, 19, 17, AppDimens.gapXl),
          children: [
            const _OrdersHero(),
            const SizedBox(height: AppDimens.gapLg),
            SearchField(
              hint: 'Search by order reference',
              onChanged: ref.read(orderSearchViewModelProvider.notifier).search,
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
              itemBuilder: (_, order) => OrderCard(order: order),
              emptyState: term.isNotEmpty
                  ? EmptyBlock(
                      icon: Icons.search_off,
                      title: 'No matching order',
                      message: 'No order number matches "$term". Check the reference and try again.',
                    )
                  : EmptyBlock(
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
            Text('YOUR FLOREX ORDERS', style: AppText.kickerSmall.copyWith(color: AppColors.accent)),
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
