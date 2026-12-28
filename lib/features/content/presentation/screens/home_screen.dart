import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/presentation/widgets/async_view.dart';
import '../../../../core/presentation/widgets/florex_app_bar.dart';
import '../../../../core/presentation/widgets/search_field.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../app/presentation/router/navigation.dart';
import '../../../app/presentation/widgets/update_banner.dart';
import '../../../auth/presentation/session_view_model.dart';
import '../../../auth/presentation/widgets/profile_avatar_button.dart';
import '../../domain/home_section.dart';
import '../content_providers.dart';
import '../widgets/home_category_grid.dart';
import '../widgets/home_config_section.dart';
import '../widgets/home_faq_section.dart';
import '../widgets/home_hero_section.dart';
import '../widgets/home_product_section.dart';
import '../widgets/home_testimonials.dart';

/// The home screen, built from the sections admin has configured.
///
/// Nothing here is hard-coded copy: the hero, the categories, the product
/// grids and the CTA strip are all `HomeSection`s from
/// `GET /content/home`. A section type this build does not know is skipped,
/// so a newer admin section never breaks an older app. The `usp_badges`
/// section (the four benefit lines) is deliberately not drawn - see
/// `HomeConfigSection`.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sections = ref.watch(homeSectionsProvider);

    return Scaffold(
      // Photo at the start, menu at the end; Wishlist and Cart live in the
      // bottom bar and the drawer.
      appBar: const FlorexAppBar(leading: ProfileAvatarButton()),
      body: RefreshIndicator(
        onRefresh: () => Future.wait([
          ref.refresh(homeSectionsProvider.future),
          ref.read(sessionViewModelProvider.notifier).refreshUser(),
        ]),
        child: ListView(
          padding: const EdgeInsets.only(bottom: AppDimens.gapXl),
          children: [
            const UpdateBanner(),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimens.gutter,
                AppDimens.gapLg,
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
