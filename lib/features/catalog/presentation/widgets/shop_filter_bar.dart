import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../auth/presentation/price_access_providers.dart';
import '../../domain/product_query.dart';
import '../catalog_providers.dart';
import '../shop_filters.dart';
import 'filter_sheet.dart';

/// The category chips, the sort control and the filter buttons above the grid.
class ShopFilterBar extends ConsumerWidget {
  const ShopFilterBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filters = ref.watch(shopFiltersProvider);
    final notifier = ref.read(shopFiltersProvider.notifier);
    final categories = ref.watch(categoriesFlatProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: AppDimens.textExtent(context, fixed: 21, text: 18),
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.zero,
            children: [
              _Chip(
                label: 'All',
                isSelected: filters.categoryId == null,
                onTap: () => notifier.setCategory(null),
              ),
              ...?categories.value?.map(
                (category) => _Chip(
                  label: category.name,
                  isSelected: filters.categoryId == category.id,
                  onTap: () => notifier.setCategory(category.id),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 15),
        _Toolbar(filters: filters),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.isSelected, required this.onTap});

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 7),
        child: ChoiceChip(
          label: Text(label),
          selected: isSelected,
          onSelected: (_) => onTap(),
        ),
      );
}

class _Toolbar extends ConsumerWidget {
  const _Toolbar({required this.filters});

  final ProductQuery filters;

  static const _sortLabels = {
    ProductSort.featured: 'Featured',
    ProductSort.newest: 'Newest',
    ProductSort.nameAsc: 'Name A–Z',
    ProductSort.nameDesc: 'Name Z–A',
    ProductSort.priceLow: 'Price: Low to High',
    ProductSort.priceHigh: 'Price: High to Low',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(shopFiltersProvider.notifier);
    final showsPrices = ref.watch(priceAccessProvider.select((access) => access.isOpen));
    final sorts = ProductSort.values.where((sort) => showsPrices || !sort.isByPrice);
    final activeCount =
        filters.colourIds.length + (filters.availableOnly ? 1 : 0) + (filters.hasPriceRange ? 1 : 0);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: const BoxDecoration(
        border: Border(top: AppDimens.hairline, bottom: AppDimens.hairline),
      ),
      // A Wrap, so the sort control drops to its own line when the active
      // filters and a long sort name do not fit side by side.
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: AppDimens.gapSm,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _FilterButton(
                label: activeCount == 0 ? 'Filters' : 'Filters · $activeCount',
                icon: Icons.tune,
                isActive: activeCount > 0,
                onTap: () => showFilterSheet(context),
              ),
              if (notifier.hasFilters)
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: _FilterButton(
                    label: 'Clear',
                    icon: Icons.close,
                    isActive: false,
                    onTap: notifier.clear,
                  ),
                ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Sort', style: AppText.micro),
              const SizedBox(width: 5),
              DropdownButton<ProductSort>(
                value: sorts.contains(filters.sort) ? filters.sort : ProductSort.featured,
                onChanged: (sort) => sort == null ? null : notifier.setSort(sort),
                underline: const SizedBox.shrink(),
                isDense: true,
                borderRadius: BorderRadius.circular(AppDimens.radiusSm),
                style: AppText.micro.copyWith(color: AppColors.plum, fontWeight: FontWeight.w700),
                items: [
                  for (final sort in sorts) DropdownMenuItem(value: sort, child: Text(_sortLabels[sort]!)),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({
    required this.label,
    required this.icon,
    required this.isActive,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: isActive ? const Color(0xFFFFF1F6) : AppColors.card,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: isActive ? AppColors.accent : AppColors.lineWarm),
          borderRadius: BorderRadius.circular(AppDimens.radiusXs),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
            child: Row(
              children: [
                Icon(icon, size: 12, color: AppColors.plum),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: AppText.micro.copyWith(color: AppColors.plum, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
      );
}
