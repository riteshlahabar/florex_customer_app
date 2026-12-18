import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../app/presentation/router/navigation.dart';

/// Turns an admin-authored CTA link into an in-app route.
///
/// Admin writes storefront paths (`/products`, `/products/red-roses`,
/// `/pages/terms`). Only shapes this app knows are honoured and a slug must
/// look like a slug, so nothing odd from the CMS reaches the router. Anything
/// unrecognised falls back to the shop, never to an arbitrary URL.
String resolveContentLink(String? link) {
  final raw = link?.trim() ?? '';
  if (raw.isEmpty) return Routes.shop;

  final path = Uri.tryParse(raw)?.path ?? '';
  final parts = path.split('/').where((p) => p.isNotEmpty).toList(growable: false);
  if (parts.isEmpty) return Routes.home;

  final slug = parts.length > 1 ? parts[1] : null;
  final isSlug = slug != null && RegExp(r'^[a-z0-9][a-z0-9-]{0,99}$').hasMatch(slug);

  return switch (parts.first) {
    'product' || 'products' when isSlug => Routes.productOf(slug),
    'product' || 'products' || 'shop' => Routes.shop,
    'category' || 'categories' when isSlug => Routes.shopInCategory(slug),
    'category' || 'categories' => Routes.categories,
    'offer' || 'offers' || 'collections' => Routes.offers,
    'page' || 'pages' when isSlug => Routes.pageOf(slug),
    'cart' => Routes.cart,
    'wishlist' => Routes.wishlist,
    'orders' => Routes.orders,
    'account' || 'profile' => Routes.profile,
    'current-order' => Routes.currentOrder,
    _ => Routes.shop,
  };
}

/// The underlined "DISCOVER THE COLLECTION ↗" call to action.
class HomeLink extends StatelessWidget {
  const HomeLink({
    required this.label,
    this.link,
    this.isOnPhoto = false,
    super.key,
  });

  final String label;
  final String? link;

  /// White with a white underline, for copy sitting over a photograph.
  final bool isOnPhoto;

  @override
  Widget build(BuildContext context) {
    final color = isOnPhoto ? AppColors.card : AppColors.berry;
    return InkWell(
      onTap: () => context.goTo(resolveContentLink(link)),
      child: Container(
        padding: const EdgeInsets.only(bottom: 6),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: isOnPhoto ? AppColors.card : const Color(0xFFB87994)),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                label.toUpperCase(),
                style: AppText.micro.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Icon(Icons.north_east, size: 11, color: color),
          ],
        ),
      ),
    );
  }
}
