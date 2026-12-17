import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/presentation/widgets/async_view.dart';
import '../../../../core/presentation/widgets/florex_app_bar.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/content_models.dart';
import '../content_providers.dart';
import '../widgets/rich_text_block.dart';

/// A CMS page: terms, privacy, about, delivery policy.
///
/// The body is HTML the server already sanitised; it is rendered as text, so
/// no markup from the CMS is ever executed on the device.
class ContentPageScreen extends ConsumerWidget {
  const ContentPageScreen({required this.slug, super.key});

  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = ref.watch(contentPageProvider(slug));

    return Scaffold(
      appBar: FlorexTitleBar(title: page.value?.title ?? 'FLOREX'),
      body: AsyncView<ContentPage>(
        value: page,
        onRetry: () => ref.invalidate(contentPageProvider(slug)),
        builder: (context, data) => ListView(
          padding: const EdgeInsets.fromLTRB(
            AppDimens.gutter,
            AppDimens.gapLg,
            AppDimens.gutter,
            AppDimens.gapXl,
          ),
          children: [
            Text(data.title, style: AppText.h1),
            if (data.updatedOn case final updated?) ...[
              const SizedBox(height: 6),
              Text('Last updated ${updated.display}', style: AppText.micro),
            ],
            const SizedBox(height: AppDimens.gapLg),
            if (data.body case final String body)
              RichTextBlock(html: body, style: AppText.body)
            else
              Text('This page has no content yet.', style: AppText.bodySmall),
          ],
        ),
      ),
    );
  }
}
