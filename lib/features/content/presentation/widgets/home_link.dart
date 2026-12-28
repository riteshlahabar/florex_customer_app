import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../app/presentation/router/navigation.dart';
import '../../../app/presentation/router/store_paths.dart';

/// Turns an admin-authored CTA link into an in-app route.
///
/// Admin writes storefront paths (`/product/red-roses`, `/about`). Anything
/// this app does not know falls back to the shop, never to an arbitrary URL.
String resolveContentLink(String? link) {
  final raw = link?.trim() ?? '';
  final path = raw.isEmpty ? null : Uri.tryParse(raw)?.path;
  return (path == null ? null : routeForStorePath(path)) ?? Routes.shop;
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
