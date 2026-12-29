import 'dart:async';

import 'package:customer_florex_app/core/error/error_code.dart';
import 'package:customer_florex_app/core/error/failure.dart';
import 'package:customer_florex_app/core/network/api_response.dart';
import 'package:customer_florex_app/features/catalog/domain/content_report.dart';
import 'package:customer_florex_app/features/catalog/domain/product_question.dart';
import 'package:customer_florex_app/features/catalog/domain/question_repository.dart';
import 'package:customer_florex_app/features/catalog/presentation/product_questions_view_model.dart';
import 'package:customer_florex_app/features/catalog/presentation/question_copy.dart';
import 'package:customer_florex_app/features/catalog/presentation/question_form_view_model.dart';
import 'package:customer_florex_app/features/catalog/presentation/question_providers.dart';
import 'package:customer_florex_app/features/catalog/presentation/report_form_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockQuestions extends Mock implements QuestionRepository {}

class _MockReporter extends Mock implements ContentReporter {}

ProductQuestion _question(int id) => ProductQuestion(id: id, question: 'Question $id?', author: 'Asha K.');

void main() {
  const slug = 'red-roses';
  late _MockQuestions questions;
  late _MockReporter reporter;
  late ProviderContainer container;

  setUpAll(() => registerFallbackValue(ReportReason.other));

  setUp(() {
    questions = _MockQuestions();
    reporter = _MockReporter();
    container = ProviderContainer.test(
      retry: (_, _) => null,
      overrides: [
        questionRepositoryProvider.overrideWithValue(questions),
        contentReporterProvider.overrideWithValue(reporter),
      ],
    );
  });

  group('the list', () {
    final provider = productQuestionsViewModelProvider(slug);

    test('shows the first page and adds the next one', () async {
      when(() => questions.questions(slug, page: any(named: 'page'))).thenAnswer((call) async {
        final page = call.namedArguments[#page] as int;
        return Paged(
          items: [_question(page * 10), _question(page * 10 + 1)],
          meta: PageMeta(currentPage: page, lastPage: 2, total: 4),
        );
      });
      container.listen(provider, (_, _) {});

      expect((await container.read(provider.future)).items.map((q) => q.id), [10, 11]);
      await container.read(provider.notifier).loadMore();
      expect(container.read(provider).value!.items.map((q) => q.id), [10, 11, 20, 21]);
    });

    test('says so when it cannot be read', () async {
      when(() => questions.questions(slug, page: 1)).thenThrow(const ServiceUnavailableFailure());
      container.listen(provider, (_, _) {});

      await expectLater(container.read(provider.future), throwsA(isA<ServiceUnavailableFailure>()));
      expect(container.read(provider).hasError, isTrue);
    });
  });

  group('asking', () {
    final provider = questionFormViewModelProvider(slug);

    test('is busy while it travels, then gives the server\'s thank-you', () async {
      final pending = Completer<String>();
      when(() => questions.ask(slug, any())).thenAnswer((_) => pending.future);
      container.listen(provider, (_, _) {});

      final sent = container.read(provider.notifier).ask('Any scent?');
      expect(container.read(provider).isSaving, isTrue);
      expect(await container.read(provider.notifier).ask('Any scent?'), isNull, reason: 'a second tap sends nothing');

      pending.complete('Thank you.');
      expect(await sent, 'Thank you.');
      expect(container.read(provider).isSaving, isFalse);
      verify(() => questions.ask(slug, 'Any scent?')).called(1);
    });

    test('a refusal lands on the field and can be cleared', () async {
      when(() => questions.ask(slug, any())).thenThrow(const ValidationFailure('Check the form.', fieldErrors: {
        questionField: ['Please write at least a few words.'],
      }));
      container.listen(provider, (_, _) {});

      expect(await container.read(provider.notifier).ask('Hm'), isNull);
      expect(container.read(provider).errorFor(questionField), 'Please write at least a few words.');

      container.read(provider.notifier).clearFailure();
      expect(container.read(provider).failure, isNull);
    });
  });

  group('reporting', () {
    const content = (productSlug: slug, target: ReportTarget.question, id: 9);
    final provider = reportFormViewModelProvider(content);

    void answer(Future<String> Function() result) =>
        when(() => reporter.report(content, reason: any(named: 'reason'), note: any(named: 'note')))
            .thenAnswer((_) => result());

    Future<String?> send() => container.read(provider.notifier).send(reason: ReportReason.spam, note: 'An advert');

    test('sends the reason and the note and gives the server\'s thank-you', () async {
      answer(() async => 'Thank you.');
      container.listen(provider, (_, _) {});

      expect(await send(), 'Thank you.');
      verify(() => reporter.report(content, reason: ReportReason.spam, note: 'An advert')).called(1);
      expect(container.read(provider).failure, isNull);
    });

    test('a second report of the same thing is told, not kept as an error', () async {
      answer(() async => throw const BusinessRuleFailure(ErrorCode.alreadyReported, 'You have already reported this.'));
      container.listen(provider, (_, _) {});

      expect(await send(), 'You have already reported this.');
      expect(container.read(provider).failure, isNull);
    });

    test('the customer\'s own words, or words no longer shown, say why', () async {
      answer(() async => throw const NotFoundFailure('Not found.'));
      container.listen(provider, (_, _) {});

      expect(await send(), isNull);
      expect(container.read(provider).formFailure, ReportFormViewModel.notReportable);
    });
  });

  test('the owner\'s wording wins; a blank or missing one is the shipped wording', () {
    const copy = QuestionCopy({'questions.title': ' Ask us ', 'questions.reason_spam': '', 'questions.intro': 4});

    expect(copy.title, 'Ask us');
    expect(copy.reasonLabel(ReportReason.spam), 'Spam or advertising');
    expect(copy.intro, 'Ask FLOREX about this flower');
  });
}
