import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/badges.dart';
import '../../../../core/presentation/widgets/section_heading.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../catalog/domain/review.dart';
import '../../domain/home_section.dart';

/// What customers said: a heading and a swipeable row of blush quote cards.
class HomeTestimonials extends StatelessWidget {
  const HomeTestimonials({required this.section, super.key});

  final TestimonialsSection section;

  @override
  Widget build(BuildContext context) {
    final reviews = section.reviews.where((r) => (r.body ?? '').trim().isNotEmpty).toList(growable: false);
    if (reviews.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 29, bottom: 14),
          child: SectionHeading(
            title: section.title ?? 'Loved by flower lovers',
            subtitle: section.subtitle,
          ),
        ),
        SizedBox(
          height: AppDimens.textExtent(context, fixed: 56, text: 138),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.zero,
            itemCount: reviews.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppDimens.gapMd),
            itemBuilder: (_, i) => _QuoteCard(review: reviews[i]),
          ),
        ),
      ],
    );
  }
}

class _QuoteCard extends StatelessWidget {
  const _QuoteCard({required this.review});

  final Review review;

  @override
  Widget build(BuildContext context) => Container(
        width: 250,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.blushTint,
          borderRadius: BorderRadius.circular(AppDimens.radiusSm),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RatingRow(rating: review.rating.toDouble(), starSize: 11),
            const SizedBox(height: AppDimens.gapMd),
            Expanded(
              child: Text(
                '“${review.body!.trim()}”',
                style: AppText.caption.copyWith(color: const Color(0xFF827680)),
                maxLines: 5,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: AppDimens.gapSm),
            Text(
              [
                review.author.isEmpty ? 'FLOREX customer' : review.author,
                if (review.isVerified) 'Verified customer',
              ].join(' · '),
              style: AppText.micro,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      );
}
