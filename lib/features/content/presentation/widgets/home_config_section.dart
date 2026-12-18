import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/core_providers.dart';
import '../../../../core/presentation/widgets/remote_image.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/home_section.dart';
import 'home_link.dart';
import 'rich_text_block.dart';

/// The home sections whose whole content is in `config`: the CTA strip and a
/// rich-text block. (`usp_badges` is recognised and deliberately left out.)
///
/// The keys are the ones admin writes (`HomeSectionFields`): `text`,
/// `button_label`, `button_link`, `background_image`; `body` as already-sanitised HTML.
class HomeConfigSection extends ConsumerWidget {
  const HomeConfigSection({required this.section, super.key});

  final ConfigSection section;

  @override
  Widget build(BuildContext context, WidgetRef ref) => switch (section.type) {
    'cta_strip' => _CtaStrip(section: section, apiBaseUrl: ref.watch(appConfigProvider).apiBaseUrl),
    // The benefit lines (curated flowers, advance booking, Nashik delivery,
    // secure checkout) are not shown in the app by the owner's decision, even
    // when admin keeps the section switched on for the website.
    'usp_badges' => const SizedBox.shrink(),
    'rich_text' => _RichText(section: section),
    _ => const SizedBox.shrink(),
  };
}

class _CtaStrip extends StatelessWidget {
  const _CtaStrip({required this.section, required this.apiBaseUrl});

  final ConfigSection section;
  final String apiBaseUrl;

  @override
  Widget build(BuildContext context) {
    final text = section.config['text'] as String?;
    final buttonLabel = section.config['button_label'] as String?;
    final image = _absoluteUrl(section.config['background_image'] as String?, apiBaseUrl);

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 29),
      constraints: const BoxConstraints(minHeight: 155),
      color: AppColors.blushStrong,

      // The copy decides the height and the photograph stretches to match it.
      // Without IntrinsicHeight a stretching Row inside a minimum height has
      // no height to stretch into, and admin copy longer than the design's
      // would be clipped by any fixed height.
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 58,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(17, 19, AppDimens.gapMd, 18),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (section.subtitle case final String line)
                      Text(line.toUpperCase(), style: AppText.kickerSmall),
                    if (section.title case final String title) ...[
                      const SizedBox(height: AppDimens.gapSm),
                      // No line limit: the strip grows with the copy (see above),
                      // so admin campaign text is never cut off.
                      Text(title, style: AppText.h3),
                    ],
                    if (text case final String body) ...[
                      const SizedBox(height: 6),
                      Text(body, style: AppText.micro),
                    ],
                    if (buttonLabel case final String label) ...[
                      const SizedBox(height: AppDimens.gapMd),
                      HomeLink(label: label, link: section.config['button_link'] as String?),
                    ],
                  ],
                ),
              ),
            ),
            if (image != null)
              Expanded(
                flex: 42,
                child: RemoteImage(url: image, semanticLabel: section.title),
              ),
          ],
        ),
      ),
    );
  }
}

class _RichText extends StatelessWidget {
  const _RichText({required this.section});

  final ConfigSection section;

  @override
  Widget build(BuildContext context) {
    final body = section.config['body'] as String?;
    if (body == null || body.trim().isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppDimens.gapXl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (section.title case final String title) ...[
            Text(title, style: AppText.h3),
            const SizedBox(height: AppDimens.gapMd),
          ],
          RichTextBlock(html: body),
        ],
      ),
    );
  }
}

/// Admin may store an image as a site-relative path; the API only makes
/// banner images absolute. Anything already absolute is left alone.
String? _absoluteUrl(String? path, String apiBaseUrl) {
  final value = path?.trim();
  if (value == null || value.isEmpty) return null;
  if (value.startsWith('http://') || value.startsWith('https://')) return value;

  final api = Uri.tryParse(apiBaseUrl);
  if (api == null) return null;
  return api.replace(path: value.startsWith('/') ? value : '/$value', query: '').toString();
}
