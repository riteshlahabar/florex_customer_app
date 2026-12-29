import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/presentation/app_providers.dart';
import '../domain/content_report.dart';

/// The words around product questions and reports.
///
/// The owner's wording (`questions.*` settings, sent with bootstrap) wins, as
/// on the website; a missing or blank one shows the wording FLOREX ships with.
class QuestionCopy {
  const QuestionCopy([this._settings = const {}]);

  final Map<String, dynamic> _settings;

  String get title => _word('title', 'Questions and answers');
  String get intro => _word('intro', 'Ask FLOREX about this flower');
  String get empty => _word('empty', 'No questions yet. Be the first to ask.');
  String get answerLabel => _word('answer_label', 'Answer from FLOREX');
  String get formTitle => _word('form_title', 'Ask a question');
  String get fieldLabel => _word('field_label', 'Your question');
  String get fieldPlaceholder => _word('field_placeholder', 'What would you like to know about these flowers?');
  String get submitButton => _word('submit_button', 'SEND QUESTION');
  String get signInLink => _word('sign_in_link', 'Sign in to ask a question');

  String get reportLink => _word('report_link', 'Report');
  String get reportTitle => _word('report_title', 'Report this content');
  String get reportIntro => _word('report_intro', 'Tell us what is wrong with it. Our team will check it.');
  String get reportReasonLabel => _word('report_reason_label', 'Reason');
  String get reportReasonPlaceholder => _word('report_reason_placeholder', 'Choose a reason');
  String get reportNoteLabel => _word('report_note_label', 'More details');
  String get reportButton => _word('report_button', 'SEND REPORT');

  String reasonLabel(ReportReason reason) => switch (reason) {
        ReportReason.spam => _word('reason_spam', 'Spam or advertising'),
        ReportReason.offensive => _word('reason_offensive', 'Offensive or abusive'),
        ReportReason.wrong => _word('reason_wrong', 'Wrong or misleading'),
        ReportReason.other => _word('reason_other', 'Something else'),
      };

  String _word(String key, String shipped) {
    final value = _settings['questions.$key'];
    return value is String && value.trim().isNotEmpty ? value.trim() : shipped;
  }
}

final questionCopyProvider = Provider<QuestionCopy>(
  (ref) => QuestionCopy(ref.watch(bootstrapProvider).value?.settings ?? const {}),
);
