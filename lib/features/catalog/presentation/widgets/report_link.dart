import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../app/presentation/router/open_signed_in.dart';
import '../../domain/content_report.dart';
import '../question_copy.dart';

/// "Report" under a review, a question or an answer. A guest signs in first.
class ReportLink extends ConsumerWidget {
  const ReportLink({required this.content, required this.text, super.key});

  final ReportedContent content;

  /// What it says, shown again on the report form.
  final String? text;

  @override
  Widget build(BuildContext context, WidgetRef ref) => InkWell(
        onTap: () => openSignedIn(
          context,
          Routes.reportOf(content),
          prompt: 'Please sign in to report this.',
          extra: text,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(
            ref.watch(questionCopyProvider).reportLink,
            style: AppText.micro.copyWith(decoration: TextDecoration.underline),
            semanticsLabel: '${ref.watch(questionCopyProvider).reportLink} this ${content.target.name}',
          ),
        ),
      );
}
