import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/remote_image.dart';
import '../../../../core/presentation/widgets/section_heading.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../app/presentation/router/navigation.dart';
import '../../../catalog/domain/category.dart';
import '../../domain/home_section.dart';

/// The category mosaic: one tall tile on the left, two stacked on the right,
/// as the design draws it. With other counts it falls back to pairs, and an
/// odd last category spans the full width rather than sitting alone in half
/// a row.
class HomeCategoryGrid extends StatelessWidget {
  const HomeCategoryGrid({required this.section, super.key});

  final CategoryGridSection section;

  @override
  Widget build(BuildContext context) {
    final categories = section.categories;
    if (categories.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (section.title case final String title)
          Padding(
            padding: const EdgeInsets.only(top: 29, bottom: 22),
            child: SectionHeading(
              title: title,
              subtitle: section.subtitle,
              trailingLabel: 'View all',
              onTrailingTap: () => context.goTo(Routes.categories),
            ),
          ),
        if (categories.length == 3) _Mosaic(categories: categories) else _Columns(categories: categories),
      ],
    );
  }
}

class _Mosaic extends StatelessWidget {
  const _Mosaic({required this.categories});

  final List<Category> categories;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 300,
        child: Row(
          children: [
            Expanded(child: _Tile(category: categories[0])),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                children: [
                  Expanded(child: _Tile(category: categories[1])),
                  const SizedBox(height: 10),
                  Expanded(child: _Tile(category: categories[2])),
                ],
              ),
            ),
          ],
        ),
      );
}

class _Columns extends StatelessWidget {
  const _Columns({required this.categories});

  final List<Category> categories;

  static const _gap = 10.0;
  static const _tileAspect = 0.95;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < categories.length; i += 2) {
      if (i > 0) rows.add(const SizedBox(height: _gap));
      final isLastAlone = i + 1 >= categories.length;
      rows.add(
        isLastAlone
            // Full width, and as tall as the tiles above it.
            ? LayoutBuilder(
                builder: (_, constraints) => SizedBox(
                  height: (constraints.maxWidth - _gap) / 2 / _tileAspect,
                  child: _Tile(category: categories[i]),
                ),
              )
            : Row(
                children: [
                  Expanded(
                    child: AspectRatio(
                      aspectRatio: _tileAspect,
                      child: _Tile(category: categories[i]),
                    ),
                  ),
                  const SizedBox(width: _gap),
                  Expanded(
                    child: AspectRatio(
                      aspectRatio: _tileAspect,
                      child: _Tile(category: categories[i + 1]),
                    ),
                  ),
                ],
              ),
      );
    }
    return Column(children: rows);
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.category});

  final Category category;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => context.goTo(Routes.shopInCategory(category.slug)),
        child: ColoredBox(
          color: AppColors.imagePlaceholder,
          child: Stack(
            fit: StackFit.expand,
            children: [
              RemoteImage(url: category.image, semanticLabel: category.name),
              const DecoratedBox(
                decoration: BoxDecoration(gradient: AppColors.photoScrim),
                child: SizedBox.expand(),
              ),
              Positioned(
                left: 13,
                right: 13,
                bottom: 13,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category.name,
                      style: AppText.h5.copyWith(color: AppColors.card),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (category.productCount case final int count)
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text(
                          '$count ${count == 1 ? 'FLOWER' : 'FLOWERS'}',
                          style: AppText.nano.copyWith(
                            color: const Color(0xFFF4DCE6),
                            letterSpacing: 1.04,
                          ),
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
