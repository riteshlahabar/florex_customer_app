import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/presentation/widgets/paged_grid.dart';
import '../../../../core/presentation/widgets/panels.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../app/presentation/router/open_signed_in.dart';
import '../../../auth/presentation/session_view_model.dart';
import '../../domain/content_report.dart';
import '../../domain/product_question.dart';
import '../product_questions_view_model.dart';
import '../question_copy.dart';
import 'report_link.dart';

/// "Questions and answers" on the product page: the published questions with
/// FLOREX's answers, and the way to ask one.
class ProductQuestions extends ConsumerWidget {
  const ProductQuestions({required this.productSlug, required this.productName, super.key});

  final String productSlug;
  final String productName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final copy = ref.watch(questionCopyProvider);
    final provider = productQuestionsViewModelProvider(productSlug);

    return Container(
      margin: const EdgeInsets.only(top: 27),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8FB),
        borderRadius: BorderRadius.circular(AppDimens.radiusSm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(copy.title, style: AppText.h3),
          const SizedBox(height: 7),
          Text(copy.intro, style: AppText.caption),
          const SizedBox(height: AppDimens.gapMd),
          PagedGrid<ProductQuestion>(
            state: ref.watch(provider),
            onRetry: () => ref.invalidate(provider),
            onLoadMore: ref.read(provider.notifier).loadMore,
            itemBuilder: (_, question) => _QuestionRow(productSlug: productSlug, question: question),
            emptyState: Align(
              alignment: Alignment.centerLeft,
              child: Text(copy.empty, style: AppText.caption),
            ),
          ),
          const SizedBox(height: AppDimens.gapMd),
          SecondaryButton(
            label: ref.watch(isSignedInProvider) ? copy.formTitle : copy.signInLink,
            icon: Icons.help_outline,
            onPressed: () => openSignedIn(
              context,
              Routes.questionOf(productSlug, productName: productName),
              prompt: 'Please sign in to ask a question.',
            ),
          ),
        ],
      ),
    );
  }
}

class _QuestionRow extends ConsumerWidget {
  const _QuestionRow({required this.productSlug, required this.question});

  final String productSlug;
  final ProductQuestion question;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            question.question,
            style: AppText.caption.copyWith(color: AppColors.ink, fontWeight: FontWeight.w700),
          ),
          _MetaLine(
            parts: [
              question.author.isEmpty ? 'FLOREX customer' : question.author,
              ?question.askedOn?.display,
            ],
            content: (productSlug: productSlug, target: ReportTarget.question, id: question.id),
            text: question.question,
          ),
          if (question.answer case final String answer)
            TintedPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ref.watch(questionCopyProvider).answerLabel,
                    style: AppText.micro.copyWith(color: AppColors.plum, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(answer, style: AppText.caption.copyWith(color: AppColors.ink)),
                  _MetaLine(
                    parts: [?question.answeredOn?.display],
                    content: (productSlug: productSlug, target: ReportTarget.answer, id: question.id),
                    text: answer,
                  ),
                ],
              ),
            ),
        ],
      );
}

/// "Asha K. · 25-12-2026", then "Report".
class _MetaLine extends StatelessWidget {
  const _MetaLine({required this.parts, required this.content, required this.text});

  final List<String> parts;
  final ReportedContent content;
  final String text;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: AppDimens.gapSm,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(parts.join(' · '), style: AppText.micro),
          ReportLink(content: content, text: text),
        ],
      );
}
