import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/notice_strip.dart';
import '../../../../core/presentation/widgets/panels.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';

/// What deleting an account removes and what FLOREX keeps. The same lists as
/// the website's /delete-account page and decision D-27a: change them together.
class DeletionSummary extends StatelessWidget {
  const DeletionSummary({super.key});

  static const _deleted = [
    'Your name, mobile number, email address and profile photo',
    'Saved addresses, cart, wishlist, notifications and registered phones',
    'Names, numbers and street addresses on your past orders, and the notes made about them',
    'Reviews and questions that are not published',
  ];

  static const _kept = [
    'Your orders, payments and refunds, without your contact details, because accounts and tax records need them',
    'The business name and GSTIN of a business that has paid for an order',
    'Published reviews and questions, without your name',
  ];

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _Points(title: 'What is deleted', points: _deleted),
      SizedBox(height: AppDimens.gapMd),
      _Points(title: 'What is kept', points: _kept),
      SizedBox(height: AppDimens.gapMd),
      NoticeStrip(
        message:
            'This cannot be undone. An account cannot be deleted while an order or a refund is open. '
            'You can sign up again with the same mobile number, as a new customer.',
      ),
    ],
  );
}

class _Points extends StatelessWidget {
  const _Points({required this.title, required this.points});

  final String title;
  final List<String> points;

  @override
  Widget build(BuildContext context) => FlorexCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppText.h5),
        for (final point in points)
          Padding(
            padding: const EdgeInsets.only(top: AppDimens.gapSm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('•  ', style: AppText.bodySmall),
                Expanded(child: Text(point, style: AppText.bodySmall)),
              ],
            ),
          ),
      ],
    ),
  );
}
