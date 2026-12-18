import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/presentation/widgets/async_view.dart';
import '../../../../core/presentation/widgets/florex_app_bar.dart';
import '../../../../core/presentation/widgets/paged_grid.dart';
import '../../../../core/presentation/widgets/panels.dart';
import '../../../../core/presentation/widgets/search_field.dart';
import '../../../../core/presentation/widgets/section_heading.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/product_card.dart';
import '../catalog_providers.dart';
import '../product_list_view_models.dart';
import '../widgets/product_grid_card.dart';

/// "Search Flowers": a query box, the category names as popular searches, and
/// the paged results.
///
/// Typing is debounced and the API needs at least two characters, so a short
/// term shows the prompt rather than firing a request per keystroke.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  static const _debounce = Duration(milliseconds: 350);

  final _controller = TextEditingController();
  Timer? _timer;
  String _term = '';

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _timer?.cancel();
    _timer = Timer(_debounce, () {
      if (mounted) setState(() => _term = value.trim());
    });
  }

  void _search(String term) {
    _timer?.cancel();
    _controller.text = term;
    setState(() => _term = term.trim());
  }

  /// A submitted search or a picked chip closes the keyboard, so the results
  /// it brings are not hidden behind it.
  void _searchAndClose(String term) {
    FocusScope.of(context).unfocus();
    _search(term);
  }

  @override
  Widget build(BuildContext context) {
    final hasTerm = _term.length >= 2;
    final results = hasTerm ? ref.watch(searchViewModelProvider(_term)) : null;

    return Scaffold(
      appBar: const FlorexTitleBar(title: 'Search Flowers'),
      body: ListView(
        // Scrolling the results drops the keyboard out of their way.
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(17, 22, 17, AppDimens.gapXl),
        children: [
          // The intro gives way once there are results, so they start higher
          // up the screen, above the keyboard.
          if (!hasTerm)
            const PageHeading(
              kicker: 'Find your favourite blooms',
              title: 'Search Flowers',
              intro: 'Search our collection by flower, bouquet or occasion and '
                  'find just the right arrangement.',
            ),
          _SearchBox(
            controller: _controller,
            onChanged: _onChanged,
            onSubmitted: _searchAndClose,
            onClear: () => _search(''),
          ),
          const SizedBox(height: AppDimens.gapXl),
          _PopularSearches(onPick: _searchAndClose),
          const SizedBox(height: AppDimens.gapMd),
          if (results == null)
            TintedPanel(
              color: const Color(0xFFFFF7FA),
              padding: const EdgeInsets.all(17),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Need a little inspiration?', style: AppText.h4),
                  const SizedBox(height: 7),
                  Text(
                    'Type at least two letters, or pick a popular search above to '
                    'discover blooms for celebrations, gifting and everyday moments.',
                    style: AppText.caption,
                  ),
                ],
              ),
            )
          else
            PagedGrid<ProductCard>(
              state: results,
              onRetry: () => ref.invalidate(searchViewModelProvider(_term)),
              onLoadMore: ref.read(searchViewModelProvider(_term).notifier).loadMore,
              gridSpacing: 11,
              header: (context, page) => Padding(
                padding: const EdgeInsets.only(bottom: 13),
                child: SectionHeading(
                  title: 'Search Results',
                  style: AppText.h3,
                  trailingLabel:
                      '${page.meta.total} ${page.meta.total == 1 ? 'PRODUCT' : 'PRODUCTS'}',
                ),
              ),
              itemBuilder: (_, product) => ProductGridCard(product: product),
              emptyState: const EmptyBlock(
                title: 'No flowers found',
                message: 'Try another flower name, or choose one of the popular '
                    'searches above.',
                icon: Icons.search_off_outlined,
              ),
            ),
        ],
      ),
    );
  }
}

class _SearchBox extends StatelessWidget {
  const _SearchBox({
    required this.controller,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppDimens.radiusSm),
          boxShadow: const [
            BoxShadow(color: Color(0x0A650D3F), blurRadius: 14, offset: Offset(0, 4)),
          ],
        ),
        child: SearchField(
          hint: 'Try "Red Roses" or "Bouquet"',
          controller: controller,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          autofocus: true,
          trailing: ValueListenableBuilder(
            valueListenable: controller,
            builder: (_, value, _) => value.text.isEmpty
                ? const SizedBox.shrink()
                : IconButton(
                    onPressed: onClear,
                    icon: const Icon(Icons.close, size: 16),
                    color: AppColors.plum,
                    tooltip: 'Clear search',
                    visualDensity: VisualDensity.compact,
                  ),
          ),
        ),
      );
}

class _PopularSearches extends ConsumerWidget {
  const _PopularSearches({required this.onPick});

  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoriesFlatProvider).value ?? const [];
    if (categories.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'POPULAR SEARCHES',
          style: AppText.micro.copyWith(
            color: const Color(0xFF9A8792),
            fontWeight: FontWeight.w700,
            letterSpacing: 1.17,
          ),
        ),
        const SizedBox(height: 11),
        Wrap(
          spacing: AppDimens.gapSm,
          runSpacing: AppDimens.gapSm,
          children: [
            for (final category in categories.take(8))
              ActionChip(
                label: Text(category.name),
                onPressed: () => onPick(category.name),
                backgroundColor: const Color(0xFFFFF8FB),
                side: const BorderSide(color: Color(0xFFEFDEE7)),
                labelStyle: AppText.micro.copyWith(color: const Color(0xFF80556B)),
              ),
          ],
        ),
      ],
    );
  }
}
