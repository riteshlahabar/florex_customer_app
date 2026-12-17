import 'package:flutter/material.dart';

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
            trailingLabel: 'ALL',
            onTrailingTap: () => context.goTo(Routes.shop),
          ),
        ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: products.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: AppDimens.gapMd,
            crossAxisSpacing: AppDimens.gapMd,
            mainAxisExtent: 300,
          ),
          itemBuilder: (_, i) => ProductMiniCard(product: products[i]),
        ),
      ],
    );
  }
}
