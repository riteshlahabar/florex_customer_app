import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/badges.dart';
import '../../../../core/presentation/widgets/panels.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/content_report.dart';
import '../../domain/product.dart';
import '../../domain/product_card.dart';
import '../../domain/review.dart';
import 'report_link.dart';

/// "Product contains", "Description" and "Care instructions" as the design's
/// hairline accordion. A section the product has no copy for is left out.
class ProductInfoPanels extends StatelessWidget {
  const ProductInfoPanels({required this.product, super.key});

  final Product product;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          if (product.contains.isNotEmpty)
            _Panel(
              title: 'Product contains',
              isInitiallyExpanded: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final line in product.contains) _Bullet(line),
                ],
              ),
            ),
          if (product.description case final String body)
            _Panel(title: 'Description', child: Text(body, style: AppText.caption)),
          if (product.careInstructions case final String body)
            _Panel(title: 'Care instructions', child: Text(body, style: AppText.caption)),
        ],
      );
}

class _Panel extends StatelessWidget {
  const _Panel({required this.title, required this.child, this.isInitiallyExpanded = false});

  final String title;
  final Widget child;
  final bool isInitiallyExpanded;

  @override
  Widget build(BuildContext context) => Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: isInitiallyExpanded,
          title: Text(
            title,
            style: AppText.caption.copyWith(
              color: const Color(0xFF594650),
              fontWeight: FontWeight.w700,
            ),
          ),
          children: [
            Align(alignment: Alignment.centerLeft, child: child),
          ],
        ),
      );
}

class _Bullet extends StatelessWidget {
  const _Bullet(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('•  ', style: AppText.caption),
            Expanded(child: Text(text, style: AppText.caption)),
          ],
        ),
      );
}

/// The amber "Offers available" strip under the product copy.
class OfferStrip extends StatelessWidget {
  const OfferStrip({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) => TintedPanel(
        color: AppColors.amberSurface,
        borderColor: AppColors.amberLine,
        padding: const EdgeInsets.all(11),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.local_offer_outlined, size: 13, color: AppColors.amberInk),
            const SizedBox(width: AppDimens.gapSm),
            Expanded(
              child: Text(
                message,
                style: AppText.micro.copyWith(color: const Color(0xFF80612B)),
              ),
            ),
          ],
        ),
      );
}

/// The reviews block: the headline score, then the approved reviews.
class ProductReviews extends StatelessWidget {
  const ProductReviews({
    required this.productSlug,
    required this.rating,
    required this.reviews,
    required this.approvedCount,
    this.action,
    super.key,
  });

  final String productSlug;
  final Rating rating;
  final List<Review> reviews;
  final int approvedCount;

  /// Shown under the reviews: "Write a review".
  final Widget? action;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(top: 27),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF8FB),
          borderRadius: BorderRadius.circular(AppDimens.radiusSm),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Product Reviews', style: AppText.h3),
            const SizedBox(height: 7),
            if (approvedCount == 0)
              Text(
                'No reviews yet. Be the first to tell us about these flowers.',
                style: AppText.caption,
              )
            else ...[
              RatingRow(rating: rating.average, ratingCount: rating.count, starSize: 11),
              const SizedBox(height: AppDimens.gapMd),
              for (final review in reviews) _ReviewRow(productSlug: productSlug, review: review),
            ],
            if (action case final Widget action) ...[
              const SizedBox(height: AppDimens.gapMd),
              action,
            ],
          ],
        ),
      );
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({required this.productSlug, required this.review});

  final String productSlug;
  final Review review;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppDimens.gapMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RatingRow(rating: review.rating.toDouble(), starSize: 10),
            if (review.body case final String body) ...[
              const SizedBox(height: 5),
              Text(
                '“$body”',
                style: AppText.caption.copyWith(color: const Color(0xFF827680)),
              ),
            ],
            const SizedBox(height: 4),
            Text(
              [
                review.author.isEmpty ? 'FLOREX customer' : review.author,
                if (review.isVerified) 'Verified customer',
                if (review.postedOn case final date?) date.display,
              ].join(' · '),
              style: AppText.micro,
            ),
            ReportLink(
              content: (productSlug: productSlug, target: ReportTarget.review, id: review.id),
              text: review.body,
            ),
          ],
        ),
      );
}
