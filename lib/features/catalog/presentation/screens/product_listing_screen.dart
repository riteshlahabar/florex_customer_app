import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/presentation/widgets/async_view.dart';
import '../../../../core/presentation/widgets/florex_app_bar.dart';
import '../../../../core/presentation/widgets/paged_grid.dart';
import '../../../../core/presentation/widgets/search_field.dart';
import '../../../../core/presentation/widgets/tool_button.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../app/presentation/router/navigation.dart';
import '../../../auth/presentation/session_view_model.dart';
import '../../domain/category.dart';
import '../../domain/product_card.dart';
import '../catalog_providers.dart';
import '../product_list_view_models.dart';
import '../shop_filters.dart';
import '../widgets/product_grid_card.dart';
import '../widgets/shop_filter_bar.dart';
import '../widgets/shop_hero.dart';

/// "Shop All Flowers": the filtered, sorted, paged product grid.
///
/// A category slug in the URL (`/category/roses`, pushed so Back returns to
/// where the category was tapped, or a `/shop?category=roses` deep link)
/// is resolved to the category id the API filters by.
class ProductListingScreen extends ConsumerStatefulWidget {
  const ProductListingScreen({this.categorySlug, super.key});

  final String? categorySlug;

  @override
  ConsumerState<ProductListingScreen> createState() => _ProductListingScreenState();
}

class _ProductListingScreenState extends ConsumerState<ProductListingScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final slug = widget.categorySlug;
    if (slug != null) {
      // The id is resolved once the category list arrives; applying it here
      // keeps the filter bar and the list in agreement from the first frame.
      WidgetsBinding.instance.addPostFrameCallback((_) => _applySlug(slug));
    }
  }

  @override
  void didUpdateWidget(ProductListingScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.categorySlug != oldWidget.categorySlug && widget.categorySlug != null) {
      _applySlug(widget.categorySlug!);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _applySlug(String slug) async {
    final List<Category> categories;
    try {
      categories = await ref.read(categoriesFlatProvider.future);
    } on Object {
      // The server refused the category list: the shop stays unfiltered.
      return;
    }
    if (!mounted) return;
    final match = categories.where((c) => c.slug == slug).firstOrNull;
    if (match != null) ref.read(shopFiltersProvider.notifier).setCategory(match.id);
  }

  /// "Shop" on the tab; the category's own name when opened for one.
  String _title() {
    final slug = widget.categorySlug;
    if (slug == null) return 'Shop';
    final categories = ref.watch(categoriesFlatProvider).value ?? const [];
    return categories.where((c) => c.slug == slug).firstOrNull?.name ?? 'Shop';
  }

  @override
  Widget build(BuildContext context) {
    // Clearing the filters empties the search box too, or it would still name
    // a search the list no longer uses.
    ref.listen(shopFiltersProvider.select((filters) => filters.search), (_, search) {
      if (search == null) _searchController.clear();
    });
    final query = ref.watch(shopFiltersProvider);
    final list = ref.watch(productListViewModelProvider(query));
    final notifier = ref.read(productListViewModelProvider(query).notifier);

    return Scaffold(
      appBar: FlorexTitleBar(
        title: _title(),
        trailing: ToolButton(
          icon: Icons.search,
          tooltip: 'Search',
          onPressed: () => context.goTo(Routes.search),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(productListViewModelProvider(query));
          await ref.read(sessionViewModelProvider.notifier).refreshUser();
        },
        child: ListView(
          padding: const EdgeInsets.only(bottom: AppDimens.gapXl),
          children: [
            const ShopHero(
              breadcrumb: ['Home', 'Shop'],
              kicker: 'Fresh flowers, beautiful moments',
              title: 'Shop All Flowers',
              intro: 'Find the perfect blooms for gifting, celebrations and everyday moments.',
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(15, 17, 15, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SearchField(
                    hint: 'Search flowers, bouquets, garlands...',
                    controller: _searchController,
                    onChanged: (value) => ref.read(shopFiltersProvider.notifier).setSearch(value),
                  ),
                  const SizedBox(height: 15),
                  const ShopFilterBar(),
                  PagedGrid<ProductCard>(
                    state: list,
                    onRetry: () => ref.invalidate(productListViewModelProvider(query)),
                    onLoadMore: notifier.loadMore,
                    gridSpacing: AppDimens.gapMd,
                    header: (context, page) => Padding(
                      padding: const EdgeInsets.only(bottom: 13),
                      child: Text(
                        'Showing ${page.items.length} of ${page.meta.total} '
                        '${page.meta.total == 1 ? 'product' : 'products'}',
                        style: AppText.micro,
                      ),
                    ),
                    itemBuilder: (_, product) => ProductGridCard(product: product),
                    emptyState: EmptyBlock(
                      title: 'No flowers found',
                      message: 'Try another search or clear the filters to see everything.',
                      actionLabel: 'Clear filters',
                      onAction: ref.read(shopFiltersProvider.notifier).clear,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

