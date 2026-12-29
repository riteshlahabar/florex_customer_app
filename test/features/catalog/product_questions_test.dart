import 'package:customer_florex_app/core/error/error_code.dart';
import 'package:customer_florex_app/core/error/failure.dart';
import 'package:customer_florex_app/core/network/api_response.dart';
import 'package:customer_florex_app/features/app/presentation/router/app_routes.dart';
import 'package:customer_florex_app/features/auth/presentation/session_view_model.dart';
import 'package:customer_florex_app/features/catalog/domain/content_report.dart';
import 'package:customer_florex_app/features/catalog/presentation/report_form_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app_harness.dart';
import '../../support/fixtures.dart';
import '../../support/screen_api.dart';

/// The fake API, thanking for a question or a report unless a test refuses it.
class _QuestionApi extends ScreenApi {
  _QuestionApi({this.refusal, this.hasQuestions = true});

  final Failure? refusal;
  final bool hasQuestions;

  @override
  Future<ApiResponse> get(String path, {Map<String, dynamic>? query}) async =>
      path.endsWith('/questions') && !hasQuestions ? ok(const <Object>[]) : super.get(path, query: query);

  @override
  Future<ApiResponse> post(String path, {Object? body, Map<String, dynamic>? query}) async {
    if (!path.endsWith('/questions') && !path.contains('/report/')) return super.post(path, body: body, query: query);
    posted[path] = body;
    if (refusal case final Failure failure) throw failure;
    return ok(const {'message': 'Thank you. Our team will check it.'});
  }
}

const _slug = 'product-1';
const _askPath = '/products/$_slug/questions';
final _askButton = find.text('ASK A QUESTION');
final _sendQuestion = find.text('SEND QUESTION');
final _sendReport = find.text('SEND REPORT');

Finder _reportLink(String target) => find.bySemanticsLabel('Report this $target');

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target);
  await AppHarness.settle(tester);
}

/// The product page, tall enough for the questions at its end.
Future<AppHarness> _openProduct(WidgetTester tester, _QuestionApi api, {bool signedIn = true}) =>
    AppHarness.open(tester, Routes.productOf(_slug), api: api, signedIn: signedIn, height: 3600);

Future<AppHarness> _openReport(WidgetTester tester, _QuestionApi api) => AppHarness.open(
      tester,
      Routes.reportOf((productSlug: _slug, target: ReportTarget.answer, id: 9)),
      api: api,
    );

Future<void> _choose(WidgetTester tester, String reason) async {
  await _tap(tester, find.byType(DropdownButtonFormField<ReportReason>));
  await tester.tap(find.text(reason).last);
  await AppHarness.settle(tester);
}

void main() {
  testWidgets('the product page lists the questions with FLOREX\'s answers', (tester) async {
    await _openProduct(tester, _QuestionApi());

    expect(find.text('Questions and answers'), findsOneWidget);
    expect(find.textContaining('How long do these flowers stay fresh'), findsOneWidget);
    expect(find.text('Priya D. · 10-12-2026'), findsOneWidget);
    // One of the two has an answer.
    expect(find.text('Answer from FLOREX'), findsOneWidget);
    expect(find.textContaining('Five to seven days'), findsOneWidget);
    expect(find.text('11-12-2026'), findsOneWidget);
    await AppHarness.drainProductTimer(tester);
  });

  testWidgets('says so when there are none yet', (tester) async {
    await _openProduct(tester, _QuestionApi(hasQuestions: false));

    expect(find.text('No questions yet. Be the first to ask.'), findsOneWidget);
    await AppHarness.drainProductTimer(tester);
  });

  testWidgets('a question is checked, sent and thanked for, back on the product page', (tester) async {
    final api = _QuestionApi();
    final app = await _openProduct(tester, api);

    await _tap(tester, _askButton);
    expect(app.location, '${Routes.question}/$_slug');

    await _tap(tester, _sendQuestion);
    expect(api.posted.containsKey(_askPath), isFalse);

    await tester.enterText(find.byType(TextFormField), 'Hm');
    await _tap(tester, _sendQuestion);
    expect(find.text('Please write at least a few words.'), findsOneWidget);
    expect(api.posted.containsKey(_askPath), isFalse);

    await tester.enterText(find.byType(TextFormField), 'Do they smell nice?');
    await _tap(tester, _sendQuestion);
    expect(api.posted[_askPath], {'question': 'Do they smell nice?'});
    expect(find.text('Thank you. Our team will check it.'), findsOneWidget);
    expect(app.location, Routes.productOf(_slug));
    await AppHarness.drainProductTimer(tester);
  });

  testWidgets('the server\'s message about the question is shown on its field', (tester) async {
    final api = _QuestionApi(
      refusal: const ValidationFailure('Check the form.', fieldErrors: {
        'question': ['Please keep it under 1,000 characters.'],
      }),
    );
    await AppHarness.open(tester, Routes.questionOf(_slug), api: api);

    await tester.enterText(find.byType(TextFormField), 'Do they smell nice?');
    await _tap(tester, _sendQuestion);
    expect(find.text('Please keep it under 1,000 characters.'), findsOneWidget);
  });

  testWidgets('a guest is asked to sign in first, and the form opens after it', (tester) async {
    final app = await _openProduct(tester, _QuestionApi(), signedIn: false);

    await _tap(tester, find.text('SIGN IN TO ASK A QUESTION'));
    expect(app.location, Routes.signIn);
    expect(find.text('Please sign in to ask a question.'), findsOneWidget);

    // Going back without signing in stays on the product.
    app.router.pop();
    await AppHarness.settle(tester);
    expect(app.location, Routes.productOf(_slug));

    await _tap(tester, _reportLink('question').first);
    expect(app.location, Routes.signIn);
    expect(app.container.read(isSignedInProvider), isFalse);
    await AppHarness.drainProductTimer(tester);
  });

  testWidgets('a review, a question and an answer each open their own report', (tester) async {
    final app = await _openProduct(tester, _QuestionApi());

    for (final (target, id) in [('review', 1), ('question', 9), ('answer', 9)]) {
      await _tap(tester, _reportLink(target).first);
      expect(app.location, '${Routes.report}/$_slug/$target/$id');
      app.router.pop();
      await AppHarness.settle(tester);
    }
    await AppHarness.drainProductTimer(tester);
  });

  testWidgets('a report needs a reason, then is sent with the note', (tester) async {
    final api = _QuestionApi();
    final app = await _openReport(tester, api);

    await _tap(tester, _sendReport);
    expect(find.text('Please choose a reason.'), findsOneWidget);
    expect(api.posted, isEmpty);

    await _choose(tester, 'Wrong or misleading');
    await tester.enterText(find.byType(TextFormField), 'Not true at all.');
    await _tap(tester, _sendReport);

    expect(api.posted['/products/$_slug/report/answer/9'], {'reason': 'wrong', 'note': 'Not true at all.'});
    expect(find.text('Thank you. Our team will check it.'), findsOneWidget);
    expect(app.location, Routes.productOf(_slug));
    await AppHarness.drainProductTimer(tester);
  });

  testWidgets('reporting twice says so and leaves the form', (tester) async {
    final app = await _openReport(
      tester,
      _QuestionApi(refusal: const BusinessRuleFailure(ErrorCode.alreadyReported, 'You have already reported this.')),
    );

    await _choose(tester, 'Spam or advertising');
    await _tap(tester, _sendReport);
    expect(find.text('You have already reported this.'), findsOneWidget);
    expect(app.location, Routes.productOf(_slug));
    await AppHarness.drainProductTimer(tester);
  });

  testWidgets('something that cannot be reported stays on the form and says why', (tester) async {
    final app = await _openReport(tester, _QuestionApi(refusal: const NotFoundFailure()));

    await _choose(tester, 'Something else');
    await _tap(tester, _sendReport);
    expect(find.text(ReportFormViewModel.notReportable.message), findsOneWidget);
    expect(app.location, startsWith(Routes.report));
  });
}
