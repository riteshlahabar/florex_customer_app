import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/presentation/widgets/async_view.dart';
import '../../../../core/presentation/widgets/florex_app_bar.dart';
import '../../../../core/presentation/widgets/panels.dart';
import '../../../../core/presentation/widgets/remote_image.dart';
import '../../../../core/presentation/widgets/section_heading.dart';
import '../../../../core/presentation/widgets/tool_button.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../app/presentation/router/navigation.dart';
import '../../../cart/presentation/cart_view_model.dart';
import '../../domain/category.dart';
import '../../domain/product_query.dart';
import '../catalog_providers.dart';
import '../product_list_view_models.dart';
import '../widgets/product_mini_card.dart';

/// "Offers & Collections": the collections to browse, and the flowers FLOREX
/// is featuring right now.
///
/// There is no offers endpoint in the API, so this is built from the real
/// catalogue: the collections are the published categories and the featured
/// row is the shop's featured sort. Coupon eligibility is applied in the cart,
/// where the server prices it.
class OffersScreen extends ConsumerWidget {
  const OffersScreen({super.key});

  static const _featured = ProductQuery(sort: ProductSort.featured);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoriesProvider);
    final featured = ref.watch(productListViewModelProvider(_featured));

    return Scaffold(
      appBar: FlorexAppBar(
        onLogoTap: () => context.go(Routes.home),
        actions: [
          ToolButton(
            icon: Icons.favorite_border,
            tooltip: 'Wishlist',
            onPressed: () => context.goTo(Routes.wishlist),
          ),
          ToolButton(
            icon: Icons.shopping_bag_outlined,
            tooltip: 'Cart',
            badge: ref.watch(cartCountProvider),
            onPressed: () => context.goTo(Routes.cart),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, AppDimens.gapXl),
        children: [
          const Breadcrumb(['Home', 'Offers & collections']),
          const SizedBox(height: 13),
          const _Intro(),
          const SizedBox(height: 23),
          SectionHeading(
            title: 'Featured Collections',
            style: AppText.h3,
            trailingLabel: 'EXPLORE FLOREX',
          ),
          const SizedBox(height: AppDimens.gapMd),
          AsyncView<List<Category>>(
            value: categories,
            onRetry: () => ref.invalidate(categoriesProvider),
            skeleton: const LoadingBlock(height: 200),
            builder: (context, list) => list.isEmpty
                ? const EmptyBlock(
                    title: 'No collections yet',
                    message: 'FLOREX has not published any collections yet.',
                  )
                : GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: EdgeInsets.zero,
                    itemCount: list.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      mainAxisExtent: 215,
                    ),
                    itemBuilder: (_, i) => _CollectionCard(category: list[i]),
                  ),
          ),
          const SizedBox(height: 20),
          const _Banner(),
          const SizedBox(height: 23),
          SectionHeading(
            title: 'Explore More Flowers',
            style: AppText.h3,
            trailingLabel: 'FRESH PICKS',
            onTrailingTap: () => context.goTo(Routes.shop),
          ),
          const SizedBox(height: AppDimens.gapMd),
          AsyncView(
            value: featured,
            onRetry: () => ref.invalidate(productListViewModelProvider(_featured)),
            skeleton: const LoadingBlock(height: 240),
            builder: (context, page) => page.items.isEmpty
                ? const EmptyBlock(
                    title: 'Nothing featured yet',
                    message: 'FLOREX has not featured any flowers yet.',
                  )
                : SizedBox(
                    height: 300,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: EdgeInsets.zero,
                      itemCount: page.items.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (_, i) => SizedBox(
                        width: 170,
                        child: ProductMiniCard(product: page.items[i]),
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: 19),
          TintedPanel(
            color: const Color(0xFFFAF6F8),
            borderColor: const Color(0xFFF0E4EA),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Offers and pricing',
                  style: AppText.micro.copyWith(
                    color: AppColors.plum,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Promotional prices and coupon eligibility are set by FLOREX. '
                  'Enter your coupon code in the cart and the discount is applied '
                  'to the eligible flowers.',
                  style: AppText.micro,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Intro extends StatelessWidget {
  const _Intro();

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(7),
        child: Stack(
          children: [
            const Positioned(
              right: 8,
              top: -24,
              child: Icon(Icons.local_florist, size: 105, color: Color(0xCCF4DCE7)),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(17),
              color: const Color(0x00000000),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'CURATED FOR EVERY MOMENT',
                    style: AppText.kickerSmall.copyWith(color: AppColors.accent),
                  ),
                  const SizedBox(height: 9),
                  Text('Offers &\nCollections', style: AppText.h2.copyWith(fontSize: 29)),
                  const SizedBox(height: AppDimens.gapSm),
                  SizedBox(
                    width: 270,
                    child: Text(
                      'Discover seasonal selections and featured flower collections '
                      'from FLOREX.',
                      style: AppText.micro,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

class _CollectionCard extends StatelessWidget {
  const _CollectionCard({required this.category});

  final Category category;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: () => context.goTo(Routes.shopInCategory(category.slug)),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.card,
            border: Border.all(color: const Color(0xFFF0E4EA)),
            borderRadius: BorderRadius.circular(AppDimens.radiusMd),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppDimens.radiusMd),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 118,
                  child: RemoteImage(url: category.image, semanticLabel: category.name),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 11, 10, 13),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'FEATURED COLLECTION',
                          style: AppText.nano.copyWith(
                            color: AppColors.accent,
                            fontSize: 7,
                            letterSpacing: 0.85,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Expanded(
                          child: Text(
                            category.name,
                            style: AppText.h4.copyWith(fontSize: 16),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          'EXPLORE COLLECTION →',
                          style: AppText.nano.copyWith(color: AppColors.plum, letterSpacing: 0.4),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

class _Banner extends StatelessWidget {
  const _Banner();

  @override
  Widget build(BuildContext context) => Container(
        height: 155,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF6A1645),
          borderRadius: BorderRadius.circular(AppDimens.radiusMd),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'EVERY FLOWER, EVERY MOMENT',
              style: AppText.kickerSmall.copyWith(color: AppColors.rose),
            ),
            const SizedBox(height: 7),
            Text(
              'Make moments bloom.',
              style: AppText.h2.copyWith(fontSize: 23, color: AppColors.card),
            ),
            const SizedBox(height: 7),
            SizedBox(
              width: 240,
              child: Text(
                'Find a thoughtful flower selection for your next celebration.',
                style: AppText.micro.copyWith(color: const Color(0xFFF8EAF0)),
              ),
            ),
          ],
        ),
      );
}
