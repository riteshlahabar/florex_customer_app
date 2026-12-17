import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/content_models.dart';

/// The question/answer accordion, used on the home screen and in Help.
class FaqList extends StatelessWidget {
  const FaqList({required this.faqs, this.initiallyExpandedFirst = false, super.key});

  final List<Faq> faqs;
  final bool initiallyExpandedFirst;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          for (var i = 0; i < faqs.length; i++)
            FaqTile(
              faq: faqs[i],
              isInitiallyExpanded: initiallyExpandedFirst && i == 0,
            ),
        ],
      );
}

/// One question. Collapsed by default; the answer is plain text from admin.
class FaqTile extends StatelessWidget {
  const FaqTile({required this.faq, this.isInitiallyExpanded = false, super.key});

  final Faq faq;
  final bool isInitiallyExpanded;

  @override
  Widget build(BuildContext context) => Theme(
        // The accordion has no splash in the design: a hairline and a chevron.
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: isInitiallyExpanded,
          title: Text(
            faq.question,
            style: AppText.caption.copyWith(
              color: AppColors.inkSoft,
              fontWeight: FontWeight.w700,
            ),
          ),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(right: AppDimens.gapMd),
                child: Text(faq.answer, style: AppText.caption),
              ),
            ),
          ],
        ),
      );
}
