import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_dimens.dart';
import '../../theme/app_text_styles.dart';

/// The pink corner label on a product photo ("BESTSELLER", "NEW ARRIVAL").
class TagBadge extends StatelessWidget {
  const TagBadge(this.label, {this.color = AppColors.accent, super.key});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
        color: color,
        child: Text(
          label.toUpperCase(),
          style: AppText.nano.copyWith(
            color: AppColors.card,
            letterSpacing: 0.5,
          ),
        ),
      );
}

/// A status pill: an order state, a payment state, a wishlist filter.
class StatusPill extends StatelessWidget {
  const StatusPill({
    required this.label,
    this.foreground = AppColors.plum,
    this.background = AppColors.blush,
    super.key,
  });

  /// Pills for the states the API reports, coloured by meaning. [status] is a
  /// code and only picks the colour; [label] is what the customer reads.
  factory StatusPill.forOrderStatus(String status, {required String label}) {
    final (fg, bg) = switch (status) {
      'delivered' || 'completed' => (AppColors.green, const Color(0xFFEFF7EB)),
      'cancelled' || 'failed' => (AppColors.danger, const Color(0xFFFDEEF1)),
      'pending_payment' || 'pending' => (AppColors.amberInk, AppColors.amberSurface),
      _ => (AppColors.plum, AppColors.blush),
    };
    return StatusPill(label: label, foreground: fg, background: bg);
  }

  final String label;
  final Color foreground;
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppDimens.radiusXs),
        ),
        child: Text(
          label.toUpperCase(),
          style: AppText.nano.copyWith(color: foreground, letterSpacing: 0.7),
        ),
      );
}

/// The small count over an icon: cart items, unread notifications.
class CountBadge extends StatelessWidget {
  const CountBadge(this.count, {this.max = 99, super.key});

  final int count;

  /// Anything above this is shown as "[max]+".
  final int max;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minWidth: 17, minHeight: 17),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: const BoxDecoration(
          color: AppColors.accent,
          borderRadius: BorderRadius.all(Radius.circular(AppDimens.radiusPill)),
        ),
        child: Text(
          count > max ? '$max+' : '$count',
          textAlign: TextAlign.center,
          style: AppText.nano.copyWith(color: AppColors.card, letterSpacing: 0),
        ),
      );
}

/// The heart that saves a product, filled when it is already on the wishlist.
class WishHeart extends StatelessWidget {
  const WishHeart({
    required this.isSaved,
    required this.onPressed,
    this.size = 28,
    this.isBusy = false,
    super.key,
  });

  final bool isSaved;
  final VoidCallback? onPressed;
  final double size;
  final bool isBusy;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: Material(
          color: AppColors.card,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: isBusy ? null : onPressed,
            child: Center(
              child: isBusy
                  ? SizedBox(
                      width: size * 0.42,
                      height: size * 0.42,
                      child: const CircularProgressIndicator(strokeWidth: 1.6),
                    )
                  : Icon(
                      isSaved ? Icons.favorite : Icons.favorite_border,
                      size: size * 0.55,
                      color: isSaved ? AppColors.accent : AppColors.plum,
                      semanticLabel: isSaved ? 'Remove from wishlist' : 'Add to wishlist',
                    ),
            ),
          ),
        ),
      );
}

/// The gold star row and rating figure used on products and reviews.
class RatingRow extends StatelessWidget {
  const RatingRow({
    required this.rating,
    this.ratingCount,
    this.reviewCount,
    this.starSize = 12,
    this.alignment = MainAxisAlignment.start,
    super.key,
  });

  final double rating;
  final int? ratingCount;
  final int? reviewCount;
  final double starSize;
  final MainAxisAlignment alignment;

  @override
  Widget build(BuildContext context) {
    final rounded = rating.round();
    // Shrink-wrapped with a loose counts line, so the row is also safe inside
    // an unbounded width (a card that sizes itself to its content).
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: alignment,
      children: [
        for (var i = 1; i <= 5; i++)
          Icon(
            i <= rounded ? Icons.star : Icons.star_border,
            size: starSize,
            color: AppColors.amber,
          ),
        const SizedBox(width: AppDimens.gapSm),
        Text(
          rating.toStringAsFixed(1),
          style: AppText.caption.copyWith(color: AppColors.ink, fontWeight: FontWeight.w700),
        ),
        if (ratingCount != null || reviewCount != null) ...[
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              _counts,
              style: AppText.micro,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ],
    );
  }

  /// A count of zero is left out rather than shown as "0 reviews", which
  /// reads as a complaint about a product nobody has reviewed yet.
  String get _counts {
    final parts = <String>[
      if (ratingCount case final int count when count > 0)
        '$count ${count == 1 ? 'rating' : 'ratings'}',
      if (reviewCount case final int count when count > 0)
        '$count ${count == 1 ? 'review' : 'reviews'}',
    ];
    return parts.isEmpty ? '' : '| ${parts.join(' · ')}';
  }
}
