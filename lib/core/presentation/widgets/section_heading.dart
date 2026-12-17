import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_dimens.dart';
import '../../theme/app_text_styles.dart';

/// The eyebrow + title + intro block that opens almost every screen.
class PageHeading extends StatelessWidget {
  const PageHeading({
    required this.title,
    this.kicker,
    this.intro,
    this.padding = const EdgeInsets.only(bottom: AppDimens.gapLg),
    super.key,
  });

  final String title;
  final String? kicker;
  final String? intro;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (kicker case final String line) ...[
              Text(line.toUpperCase(), style: AppText.kicker),
              const SizedBox(height: 7),
            ],
            Text(title, style: AppText.h1),
            if (intro case final String line) ...[
              const SizedBox(height: AppDimens.gapSm),
              Text(line, style: AppText.bodySmall),
            ],
          ],
        ),
      );
}

/// A section title with an optional trailing action ("VIEW ALL ↗") or a count.
class SectionHeading extends StatelessWidget {
  const SectionHeading({
    required this.title,
    this.subtitle,
    this.trailingLabel,
    this.onTrailingTap,
    this.style,
    super.key,
  });

  final String title;
  final String? subtitle;
  final String? trailingLabel;
  final VoidCallback? onTrailingTap;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: style ?? AppText.h2),
                if (subtitle case final String line) ...[
                  const SizedBox(height: 5),
                  Text(line, style: AppText.micro),
                ],
              ],
            ),
          ),
          if (trailingLabel case final String label)
            Padding(
              padding: const EdgeInsets.only(left: AppDimens.gapSm, bottom: 4),
              child: onTrailingTap == null
                  ? Text(label, style: _trailingStyle)
                  : InkWell(
                      onTap: onTrailingTap,
                      child: Row(
                        children: [
                          Text(label, style: _trailingStyle),
                          const SizedBox(width: 3),
                          const Icon(Icons.north_east, size: 10, color: AppColors.berry),
                        ],
                      ),
                    ),
            ),
        ],
      );

  static final _trailingStyle = AppText.micro.copyWith(
    color: AppColors.berry,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.9,
  );
}

/// The "HOME / SHOP / PRODUCT DETAILS" trail above a page title.
class Breadcrumb extends StatelessWidget {
  const Breadcrumb(this.parts, {super.key});

  final List<String> parts;

  @override
  Widget build(BuildContext context) => Text(
        parts.map((p) => p.toUpperCase()).join(' / '),
        style: AppText.micro.copyWith(letterSpacing: 0.4),
      );
}
