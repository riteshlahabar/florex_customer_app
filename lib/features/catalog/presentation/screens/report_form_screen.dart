import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/presentation/widgets/florex_app_bar.dart';
import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/presentation/widgets/florex_field.dart';
import '../../../../core/presentation/widgets/florex_form.dart';
import '../../../../core/presentation/widgets/notice_strip.dart';
import '../../../../core/presentation/widgets/panels.dart';
import '../../../../core/presentation/widgets/toast.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../domain/content_report.dart';
import '../question_copy.dart';
import '../report_form_view_model.dart';
import '../widgets/report_reason_field.dart';

/// Reporting a review, a question or an answer: why (required) and, if the
/// customer wants, more details. The words are the `questions.report_*` settings.
class ReportFormScreen extends ConsumerStatefulWidget {
  const ReportFormScreen({required this.content, this.text, super.key});

  final ReportedContent content;

  /// What is being reported, shown above the form.
  final String? text;

  @override
  ConsumerState<ReportFormScreen> createState() => _ReportFormScreenState();
}

class _ReportFormScreenState extends ConsumerState<ReportFormScreen> {
  final _form = GlobalKey<FlorexFormState>();
  final _reason = ValueNotifier<ReportReason?>(null);
  final _note = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final provider = reportFormViewModelProvider(widget.content);
    final viewModel = ref.read(provider.notifier);
    if (ref.read(provider).failure != null) {
      viewModel.clearFailure();
      // The fields must let go of the server's last messages before they validate.
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
    }
    if (!_form.currentState!.validateAndReveal()) return;

    final message = await viewModel.send(reason: _reason.value!, note: _note.text);
    if (!mounted) return;

    if (message != null) {
      showToast(context, message);
      context.canPop() ? context.pop() : context.go(Routes.productOf(widget.content.productSlug));
    } else if (ref.read(provider).failure is ValidationFailure) {
      // Once the fields have been rebuilt with the server's messages.
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      _form.currentState!.validateAndReveal();
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(questionCopyProvider);
    final saving = ref.watch(reportFormViewModelProvider(widget.content));

    return Scaffold(
      appBar: FlorexTitleBar(title: copy.reportTitle),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 17, 16, 30),
        children: [
          Text(copy.reportIntro, style: AppText.bodySmall),
          if (widget.text case final String text)
            TintedPanel(
              margin: const EdgeInsets.only(top: 17),
              child: Text(text, style: AppText.caption.copyWith(color: AppColors.ink)),
            ),
          const SizedBox(height: 17),
          FlorexForm(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (NoticeStrip.forFailure(saving.formFailure) case final Widget notice) notice,
                ReportReasonField(
                  controller: _reason,
                  copy: copy,
                  serverError: saving.errorFor(ReportFields.reason),
                ),
                FlorexField(
                  label: copy.reportNoteLabel,
                  controller: _note,
                  maxLines: 4,
                  maxLength: 500,
                  keyboardType: TextInputType.multiline,
                  serverError: saving.errorFor(ReportFields.note),
                ),
                PrimaryButton(
                  label: copy.reportButton,
                  isBusy: saving.isSaving,
                  onPressed: saving.isSaving ? null : _submit,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
