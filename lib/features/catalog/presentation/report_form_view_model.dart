import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/error_code.dart';
import '../../../core/error/failure.dart';
import '../../../core/presentation/form_save_state.dart';
import '../../../core/presentation/mutation.dart';
import '../domain/content_report.dart';
import 'question_providers.dart';

/// The two report fields, named as the API names them.
abstract final class ReportFields {
  static const reason = 'reason';
  static const note = 'note';
}

/// Reporting one review, question or answer.
class ReportFormViewModel extends Notifier<FormSaveState> {
  ReportFormViewModel(this.content);

  final ReportedContent content;

  /// The server answers "not found" for the customer's own words and for
  /// anything no longer shown, and does not say which.
  static const notReportable = NotFoundFailure('This cannot be reported: it is your own, or it is no longer shown.');

  @override
  FormSaveState build() => const FormSaveState();

  /// Sends the report. Returns what to tell the customer once it is over - the
  /// server's thank-you, or that they reported this before - or null when it
  /// was refused; the state then holds why.
  Future<String?> send({required ReportReason reason, String? note}) async {
    if (state.isSaving) return null;
    state = const FormSaveState(isSaving: true);

    String? message;
    final failure = await runMutation(
      () async => message = await ref.read(contentReporterProvider).report(content, reason: reason, note: note),
    );
    final isRepeat = failure is BusinessRuleFailure && failure.code == ErrorCode.alreadyReported;
    if (ref.mounted) {
      state = FormSaveState(
        failure: switch (failure) {
          _ when isRepeat => null,
          NotFoundFailure() => notReportable,
          _ => failure,
        },
      );
    }
    return isRepeat ? failure.message : message;
  }

  /// Drops the server's last messages before the form validates again.
  void clearFailure() {
    if (state.failure != null) state = const FormSaveState();
  }
}

final reportFormViewModelProvider = NotifierProvider.autoDispose
    .family<ReportFormViewModel, FormSaveState, ReportedContent>(ReportFormViewModel.new);
