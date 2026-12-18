import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/json/json_reader.dart';
import '../../../../core/presentation/widgets/async_view.dart';
import '../../../../core/presentation/widgets/panels.dart';
import '../../../../core/presentation/widgets/section_heading.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/types/address_format.dart';
import '../../../app/presentation/app_providers.dart';
import '../../../content/domain/content_models.dart';
import '../../../content/presentation/content_providers.dart';
import '../../../content/presentation/widgets/faq_list.dart';
import 'contact_form.dart';

/// The help tab: the admin-managed FAQs, then the contact form.
class HelpTab extends ConsumerWidget {
  const HelpTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final faqs = ref.watch(faqsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(title: 'Frequently asked questions', style: AppText.h3),
        const SizedBox(height: AppDimens.gapSm),
        AsyncView<List<FaqGroup>>(
          value: faqs,
          onRetry: () => ref.invalidate(faqsProvider),
          skeleton: const LoadingBlock(height: 160),
          builder: (context, groups) => groups.isEmpty
              ? const EmptyBlock(
                  icon: Icons.help_outline,
                  title: 'No questions yet',
                  message: 'FLOREX has not published any questions and answers yet.',
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final group in groups) ...[
                      if (group.category.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: AppDimens.gapMd, bottom: 4),
                          child: Text(
                            group.category.toUpperCase(),
                            style: AppText.nano.copyWith(
                              color: AppColors.accent,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                      FaqList(faqs: group.items),
                    ],
                  ],
                ),
        ),
        const SizedBox(height: AppDimens.gapXl),
        SectionHeading(title: 'Contact FLOREX', style: AppText.h3),
        const SizedBox(height: AppDimens.gapMd),
        const _ServiceAreaCard(),
        const SizedBox(height: AppDimens.gapMd),
        const ContactForm(),
      ],
    );
  }
}

class _ServiceAreaCard extends ConsumerWidget {
  const _ServiceAreaCard();

  /// FLOREX's own address, from the admin's contact settings.
  static List<String> _address(Map<String, dynamic> settings) {
    String? part(String key) => settings.strOrNull('contact.$key');

    return addressLines(
      fullAddress: part('address'),
      area: part('area'),
      city: part('city'),
      landmark: part('landmark'),
      district: part('district'),
      state: part('state'),
      pincode: part('pincode'),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final address = _address(ref.watch(bootstrapProvider).value?.settings ?? const {});

    return TintedPanel(
        color: AppColors.blushTint,
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (address.isNotEmpty)
              _Row(
                icon: Icons.location_on_outlined,
                title: 'Location',
                body: address.join('\n'),
              ),
            _Row(
              icon: Icons.map_outlined,
              title: 'Service area',
              body: 'Configured Nashik PIN codes, advance booking only',
            ),
            _Row(
              icon: Icons.schedule_outlined,
              title: 'Delivery',
              body: 'A future date and an available time slot, chosen at checkout',
            ),
          ],
        ),
      );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: AppColors.card, shape: BoxShape.circle),
              child: Icon(icon, size: 14, color: AppColors.berry),
            ),
            const SizedBox(width: AppDimens.gapMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppText.caption.copyWith(
                      color: AppColors.plum,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(body, style: AppText.micro),
                ],
              ),
            ),
          ],
        ),
      );
}
