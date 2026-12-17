import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/presentation/widgets/async_view.dart';
import '../../../../core/presentation/widgets/florex_app_bar.dart';
import '../../../../core/presentation/widgets/remote_image.dart';
import '../../../../core/presentation/widgets/search_field.dart';
import '../../../../core/presentation/widgets/section_heading.dart';
import '../../../../core/presentation/widgets/tool_button.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../app/presentation/router/navigation.dart';
import '../../../cart/presentation/cart_view_model.dart';
import '../../domain/category.dart';
import '../catalog_providers.dart';

/// "Shop by Category": every menu category as a photo card.
///
/// The search box filters the categories already loaded - it is a way through
/// a long list, not a product search, which is what the search screen is for.
class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  String _filter = '';

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoriesProvider);

    return Scaffold(
      appBar: FlorexAppBar(
        onLogoTap: () => context.go(Routes.home),
        actions: [
          ToolButton(
            icon: Icons.search,
            tooltip: 'Search flowers',
            onPressed: () => context.goTo(Routes.search),
          ),
          ToolButton(
            icon: Icons.shopping_bag_outlined,
            tooltip: 'Cart',
            badge: ref.watch(cartCountProvider),
            onPressed: () => context.goTo(Routes.cart),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(categoriesProvider.future),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppDimens.gapLg,
            22,
            AppDimens.gapLg,
            AppDimens.gapXl,
          ),
          children: [
            const Breadcrumb(['Home', 'Categories']),
            const SizedBox(height: AppDimens.gapMd),
            const PageHeading(
              kicker: 'Find your perfect flowers',
              title: 'Shop by Category',
              intro: 'Explore our collection of fresh flowers and thoughtful '
                  'arrangements for every occasion.',
            ),
            SearchField(
              hint: 'Search flower categories...',
              onChanged: (value) => setState(() => _filter = value.trim().toLowerCase()),
            ),
            const SizedBox(height: 23),
            AsyncView<List<Category>>(
              value: categories,
              onRetry: () => ref.invalidate(categoriesProvider),
              builder: (context, all) {
                final shown = _filter.isEmpty
                    ? all
                    : all
                        .where((c) => c.name.toLowerCase().contains(_filter))
                        .toList(growable: false);

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SectionHeading(
                      title: 'All Categories',
                      style: AppText.h3,
                      trailingLabel:
                          '${shown.length} ${shown.length == 1 ? 'COLLECTION' : 'COLLECTIONS'}',
                    ),
                    const SizedBox(height: 13),
                    if (shown.isEmpty)
                      EmptyBlock(
                        title: 'Nothing matches',
                        message: 'No category is called "$_filter". Try another word.',
                      )
                    else
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        padding: EdgeInsets.zero,
                        itemCount: shown.length,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 13,
                          mainAxisSpacing: 13,
                          mainAxisExtent: 220,
                        ),
                        itemBuilder: (_, i) => _CategoryCard(category: shown[i]),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.category});

  final Category category;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: () => context.goTo(Routes.shopInCategory(category.slug)),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.card,
            border: Border.all(color: const Color(0xFFF1E7EC)),
            borderRadius: BorderRadius.circular(7),
            boxShadow: AppDimens.cardShadow,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(7),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 154,
                  child: RemoteImage(url: category.image, semanticLabel: category.name),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(11, 11, 11, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            category.name,
                            style: AppText.h4.copyWith(fontSize: 16),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Row(
                          children: [
                            Text(
                              'EXPLORE',
                              style: AppText.nano.copyWith(
                                color: AppColors.accent,
                                letterSpacing: 0.9,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(Icons.north_east, size: 9, color: AppColors.accent),
                          ],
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
