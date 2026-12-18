import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/equal_height_grid.dart';
import '../../../../core/presentation/widgets/section_heading.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../app/presentation/router/navigation.dart';
import '../../../catalog/presentation/widgets/product_mini_card.dart';
import '../../domain/home_section.dart';

/// A product section from admin: a heading, then the two-column grid of cards
/// the design uses for "Favourites, freshly picked" and "Top Selling Flowers".
class HomeProductSection extends StatelessWidget {
  const HomeProductSection({required this.section, super.key});

  final ProductCarouselSection section;

  @override
  Widget build(BuildContext context) {
    final products = section.products;
    if (products.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 27, bottom: 13),
          child: SectionHeading(
            title: section.title ?? 'Favourites, freshly picked.',
            subtitle: section.subtitle,
            trailingLabel: 'View all',
            onTrailingTap: () => context.goTo(Routes.shop),
          ),
        ),
        EqualHeightGrid(
          spacing: AppDimens.gapMd,
          itemCount: products.length,
          itemBuilder: (_, i) => ProductMiniCard(product: products[i]),
        ),
      ],
    );
  }
}
