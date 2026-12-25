import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/presentation/widgets/async_view.dart';
import '../../../../core/presentation/widgets/florex_app_bar.dart';
import '../../../../core/presentation/widgets/paged_grid.dart';
import '../../../../core/presentation/widgets/section_heading.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../app/presentation/router/navigation.dart';
import '../../../auth/presentation/session_view_model.dart';
import '../../../catalog/domain/product_card.dart';
import '../widgets/wishlist_row.dart';
import '../wishlist_view_model.dart';

/// "Saved flowers": the signed-in customer's wishlist.
///
/// The wishlist lives on the server, so a guest is shown the way to sign in
/// rather than an empty list that would silently lose their taps.
class WishlistScreen extends ConsumerWidget {
  const WishlistScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSignedIn = ref.watch(isSignedInProvider);

    return Scaffold(
      appBar: const FlorexTitleBar(title: 'My Wishlist'),
      body: isSignedIn ? const _SavedList() : const _GuestPrompt(),
    );
  }
}

class _SavedList extends ConsumerWidget {
  const _SavedList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wishlist = ref.watch(wishlistViewModelProvider);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(wishlistViewModelProvider);
        await ref.read(sessionViewModelProvider.notifier).refreshUser();
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(17, 19, 17, AppDimens.gapXl),
        children: [
          PagedGrid<ProductCard>(
            state: wishlist,
            onRetry: () => ref.invalidate(wishlistViewModelProvider),
            onLoadMore: ref.read(wishlistViewModelProvider.notifier).loadMore,
            header: (context, page) => Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: SectionHeading(
                title: 'Saved flowers',
                subtitle: 'Your favourite blooms, all in one place.',
                trailingLabel: '${page.meta.total} ${page.meta.total == 1 ? 'ITEM' : 'ITEMS'}',
              ),
            ),
            itemBuilder: (_, product) => WishlistRow(product: product),
            emptyState: EmptyBlock(
              icon: Icons.favorite_border,
              title: 'Your wishlist is empty',
              message: 'Save the flowers you love and they will be waiting here '
                  'whenever you return.',
              actionLabel: 'Explore flowers',
              onAction: () => context.go(Routes.shop),
            ),
          ),
        ],
      ),
    );
  }
}

class _GuestPrompt extends StatelessWidget {
  const _GuestPrompt();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(AppDimens.gutter),
        child: Column(
          children: [
            const SizedBox(height: AppDimens.gapXl),
            EmptyBlock(
              icon: Icons.favorite_border,
              title: 'Sign in to save flowers',
              message: 'Your wishlist is kept with your FLOREX account, so it is '
                  'there on every device.',
              actionLabel: 'Sign in',
              onAction: () => context.goTo(Routes.signIn),
            ),
            const SizedBox(height: AppDimens.gapLg),
            Text(
              'You can browse our flowers without an account.',
              style: AppText.micro.copyWith(color: AppColors.muted),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
}
