import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/panels.dart';
import '../../../../core/presentation/widgets/section_heading.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/home_section.dart';
import 'faq_list.dart';

/// The home FAQ block: a heading, admin's side-card copy, then the accordion.
class HomeFaqSection extends StatelessWidget {
  const HomeFaqSection({required this.section, super.key});

  final FaqListSection section;

  @override
  Widget build(BuildContext context) {
    if (section.faqs.isEmpty) return const SizedBox.shrink();

    final introTitle = section.config['intro_title'] as String?;
    final introText = section.config['intro_text'] as String?;

    return Padding(
      padding: const EdgeInsets.only(top: 29, bottom: AppDimens.gapLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeading(
            title: section.title ?? 'Good to know',
            subtitle: section.subtitle,
          ),
          if (introTitle != null || introText != null) ...[
            const SizedBox(height: AppDimens.gapMd),
            TintedPanel(
              color: AppColors.blushTint,
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (introTitle case final String title)
                    Text(title, style: AppText.h4.copyWith(fontSize: 16)),
                  if (introText case final String text) ...[
                    const SizedBox(height: 5),
                    Text(text, style: AppText.micro),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: AppDimens.gapSm),
          FaqList(faqs: section.faqs, initiallyExpandedFirst: true),
        ],
      ),
    );
  }
}
