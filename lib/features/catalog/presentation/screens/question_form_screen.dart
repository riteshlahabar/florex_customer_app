import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/presentation/widgets/checkout_hero.dart';
import '../../../../core/presentation/widgets/florex_app_bar.dart';
import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/presentation/widgets/florex_field.dart';
import '../../../../core/presentation/widgets/florex_form.dart';
import '../../../../core/presentation/widgets/notice_strip.dart';
import '../../../../core/presentation/widgets/toast.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../question_copy.dart';
import '../question_form_view_model.dart';

/// Asking FLOREX a question about one product. Rules mirror the server's: 4 to
/// 1,000 characters. FLOREX checks it before it appears on the product page.
class QuestionFormScreen extends ConsumerStatefulWidget {
  const QuestionFormScreen({required this.productSlug, this.productName, super.key});

  final String productSlug;
  final String? productName;

  @override
  ConsumerState<QuestionFormScreen> createState() => _QuestionFormScreenState();
}

class _QuestionFormScreenState extends ConsumerState<QuestionFormScreen> {
  final _form = GlobalKey<FlorexFormState>();
  final _question = TextEditingController();

  @override
  void dispose() {
    _question.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final provider = questionFormViewModelProvider(widget.productSlug);
    final viewModel = ref.read(provider.notifier);
    if (ref.read(provider).failure != null) {
      viewModel.clearFailure();
      // The field must let go of the server's last message before it validates.
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
    }
    if (!_form.currentState!.validateAndReveal()) return;

    final thanks = await viewModel.ask(_question.text);
    if (!mounted) return;

    if (thanks != null) {
      showToast(context, thanks);
      context.canPop() ? context.pop() : context.go(Routes.productOf(widget.productSlug));
    } else if (ref.read(provider).failure is ValidationFailure) {
      // Once the field has been rebuilt with the server's message.
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      _form.currentState!.validateAndReveal();
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(questionCopyProvider);
    final saving = ref.watch(questionFormViewModelProvider(widget.productSlug));

    return Scaffold(
      appBar: FlorexTitleBar(title: copy.formTitle),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 17, 16, 30),
        children: [
          CheckoutHero(
            kicker: copy.title,
            title: widget.productName ?? copy.formTitle,
            intro: copy.intro,
          ),
          const SizedBox(height: 17),
          FlorexForm(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (NoticeStrip.forFailure(saving.formFailure) case final Widget notice) notice,
                FlorexField(
                  label: copy.fieldLabel,
                  controller: _question,
                  isRequired: true,
                  hint: copy.fieldPlaceholder,
                  maxLines: 5,
                  maxLength: 1000,
                  keyboardType: TextInputType.multiline,
                  serverError: saving.errorFor(questionField),
                  validator: (value) => value.length < 4 ? 'Please write at least a few words.' : null,
                ),
                PrimaryButton(
                  label: copy.submitButton,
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
