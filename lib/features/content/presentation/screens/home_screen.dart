import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/presentation/widgets/async_view.dart';
import '../../../../core/presentation/widgets/florex_app_bar.dart';
import '../../../../core/presentation/widgets/search_field.dart';
import '../../../../core/presentation/widgets/tool_button.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../app/presentation/router/navigation.dart';
import '../../../cart/presentation/cart_view_model.dart';
import '../../domain/home_section.dart';
import '../content_providers.dart';
import '../widgets/home_category_grid.dart';
import '../widgets/home_config_section.dart';
import '../widgets/home_faq_section.dart';
import '../widgets/home_hero_section.dart';
import '../widgets/home_product_section.dart';
import '../widgets/home_testimonials.dart';
import '../widgets/location_bar.dart';

/// The home screen, built from the sections admin has configured.
///
/// Nothing here is hard-coded copy: the hero, the categories, the product
/// grids and the promise strips are all `HomeSection`s from
/// `GET /content/home`. A section type this build does not know is skipped,
/// so a newer admin section never breaks an older app.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sections = ref.watch(homeSectionsProvider);
    final cartCount = ref.watch(cartCountProvider);

    return Scaffold(
      appBar: FlorexAppBar(
        actions: [
          ToolButton(
            icon: Icons.favorite_border,
            tooltip: 'Wishlist',
            onPressed: () => context.goTo(Routes.wishlist),
          ),
          ToolButton(
            icon: Icons.shopping_bag_outlined,
            tooltip: 'Cart',
            badge: cartCount,
            onPressed: () => context.goTo(Routes.cart),
          ),
          ToolButton(
            icon: Icons.person_outline,
            tooltip: 'Account',
            onPressed: () => context.goTo(Routes.account),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(homeSectionsProvider.future),
        child: ListView(
          padding: const EdgeInsets.only(bottom: AppDimens.gapXl),
          children: [
            const LocationBar(),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimens.gutter,
                0,
                AppDimens.gutter,
                AppDimens.gapLg,
              ),
              child: SearchField(
                hint: 'Search flowers, bouquets, occasions',
                readOnly: true,
                onTap: () => context.goTo(Routes.search),
              ),
            ),
            AsyncView<List<HomeSection>>(
              value: sections,
              onRetry: () => ref.invalidate(homeSectionsProvider),
              skeleton: const LoadingBlock(height: 420),
              builder: (_, list) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppDimens.gutter),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [for (final section in list) _section(section)],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// One widget per section type. [UnknownSection] renders nothing.
  Widget _section(HomeSection section) => switch (section) {
        HeroSliderSection() => HomeHeroSection(section: section),
        CategoryGridSection() => HomeCategoryGrid(section: section),
        ProductCarouselSection() => HomeProductSection(section: section),
        TestimonialsSection() => HomeTestimonials(section: section),
        FaqListSection() => HomeFaqSection(section: section),
        ConfigSection() => HomeConfigSection(section: section),
        UnknownSection() => const SizedBox.shrink(),
      };
}
