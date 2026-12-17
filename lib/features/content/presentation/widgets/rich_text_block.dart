import 'package:flutter/material.dart';

import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Renders a CMS body as text.
///
/// The server sanitises the HTML it stores, but this app has no HTML renderer
/// (that would be another package, and a renderer is a wide attack surface for
/// something only used on policy pages). Block tags become paragraph breaks,
/// list items get a bullet, every other tag is dropped and entities are
/// decoded - so the copy reads correctly and no markup is ever executed.
class RichTextBlock extends StatelessWidget {
  const RichTextBlock({required this.html, this.style, super.key});

  final String html;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final paragraphs = htmlToParagraphs(html);
    if (paragraphs.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final paragraph in paragraphs)
          Padding(
            padding: const EdgeInsets.only(bottom: AppDimens.gapSm),
            child: Text(paragraph, style: style ?? AppText.bodySmall),
          ),
      ],
    );
  }
}

/// Flattens sanitised HTML into readable paragraphs.
List<String> htmlToParagraphs(String html) {
  var text = html
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'</(p|div|h[1-6]|ul|ol|tr|blockquote)>', caseSensitive: false), '\n\n')
      .replaceAll(RegExp(r'<li[^>]*>', caseSensitive: false), '\n• ')
      .replaceAll(RegExp(r'<[^>]+>'), '');

  const entities = {
    '&nbsp;': ' ',
    '&amp;': '&',
    '&lt;': '<',
    '&gt;': '>',
    '&quot;': '"',
    '&#39;': "'",
    '&rsquo;': '’',
    '&lsquo;': '‘',
    '&mdash;': '—',
    '&ndash;': '–',
  };
  entities.forEach((entity, value) => text = text.replaceAll(entity, value));

  return text
      .split(RegExp(r'\n\s*\n'))
      .map((p) => p.trim().replaceAll(RegExp(r'[ \t]+'), ' '))
      .where((p) => p.isNotEmpty)
      .toList(growable: false);
}
