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
/// as the design draws it. With other counts it falls back to a plain pair of
/// columns so an admin adding a fourth category never breaks the layout.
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
              trailingLabel: 'VIEW ALL',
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

  @override
  Widget build(BuildContext context) => GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        itemCount: categories.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 0.95,
        ),
        itemBuilder: (_, i) => _Tile(category: categories[i]),
      );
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
                      style: AppText.h4.copyWith(color: AppColors.card),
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
