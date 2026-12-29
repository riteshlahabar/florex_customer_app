import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/presentation/form_save_state.dart';
import '../../../core/presentation/mutation.dart';
import 'question_providers.dart';

/// The field of the question form, named as the API names it, so a server 422
/// lands on it.
const questionField = 'question';

/// Asking a question about one product. FLOREX checks it before it appears, so
/// success means "received", not "published".
class QuestionFormViewModel extends Notifier<FormSaveState> {
  QuestionFormViewModel(this.productSlug);

  final String productSlug;

  @override
  FormSaveState build() => const FormSaveState();

  /// Sends the question. Returns the server's thank-you, or null when it was
  /// refused; the state then holds why.
  Future<String?> ask(String question) async {
    if (state.isSaving) return null;
    state = const FormSaveState(isSaving: true);

    String? thanks;
    final failure = await runMutation(
      () async => thanks = await ref.read(questionRepositoryProvider).ask(productSlug, question),
    );
    if (ref.mounted) state = FormSaveState(failure: failure);
    return thanks;
  }

  /// Drops the server's last messages before the form validates again.
  void clearFailure() {
    if (state.failure != null) state = const FormSaveState();
  }
}

final questionFormViewModelProvider =
    NotifierProvider.autoDispose.family<QuestionFormViewModel, FormSaveState, String>(QuestionFormViewModel.new);
