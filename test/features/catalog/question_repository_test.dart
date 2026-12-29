import 'package:customer_florex_app/core/error/error_code.dart';
import 'package:customer_florex_app/core/error/failure.dart';
import 'package:customer_florex_app/core/network/api_client.dart';
import 'package:customer_florex_app/core/network/api_response.dart';
import 'package:customer_florex_app/features/catalog/data/question_repository_impl.dart';
import 'package:customer_florex_app/features/catalog/domain/content_report.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/fixtures.dart';

class _MockApi extends Mock implements ApiClient {}

/// `/products/{slug}/questions` and `/products/{slug}/report/{target}/{id}`.
void main() {
  late _MockApi api;
  late QuestionRepositoryImpl repository;

  setUp(() {
    api = _MockApi();
    repository = QuestionRepositoryImpl(api);
  });

  void answerPost(String path, ApiResponse Function() answer) =>
      when(() => api.post(path, body: any(named: 'body'))).thenAnswer((_) async => answer());

  test('reads a page of questions, answered or not, with its place in the list', () async {
    when(() => api.get('/products/red-roses/questions', query: any(named: 'query'))).thenAnswer(
      (_) async => ok([
        {
          'id': 9,
          'question': 'How long do they last?',
          'author': 'Asha K.',
          'asked_on': '25-12-2026',
          'answer': 'About a week.',
          'answered_on': '26-12-2026',
        },
        {'id': 8, 'question': 'Any scent?', 'author': null, 'asked_on': '24-12-2026', 'answer': null, 'answered_on': null},
      ], const {
        'current_page': 2,
        'per_page': 5,
        'total': 12,
        'last_page': 3,
      }),
    );

    final page = await repository.questions('red-roses', page: 2);

    verify(() => api.get('/products/red-roses/questions', query: {'page': 2, 'per_page': 5})).called(1);
    final [answered, open] = page.items;
    expect((answered.id, answered.author, answered.askedOn?.display), (9, 'Asha K.', '25-12-2026'));
    expect((answered.answer, answered.answeredOn?.display), ('About a week.', '26-12-2026'));
    expect((open.author, open.answer, open.answeredOn), ('', null, null));
    expect(page.meta.total, 12);
    expect(page.meta.hasMore, isTrue);
  });

  test('asking sends the trimmed question and returns the server\'s thank-you', () async {
    answerPost('/products/red-roses/questions', () => ok({'message': 'Thank you. We will check it.', 'status': 'pending'}));

    expect(await repository.ask('red-roses', '  Any scent?  '), 'Thank you. We will check it.');
    verify(() => api.post('/products/red-roses/questions', body: {'question': 'Any scent?'})).called(1);
  });

  test('a refused question passes the failure on', () async {
    answerPost('/products/red-roses/questions', () => throw const ValidationFailure('Check the form.'));

    expect(repository.ask('red-roses', 'Hm'), throwsA(isA<ValidationFailure>()));
  });

  test('a report names what it is about, and sends a note only when there is one', () async {
    answerPost('/products/red-roses/report/answer/9', () => ok({'message': 'Thank you.'}));
    const content = (productSlug: 'red-roses', target: ReportTarget.answer, id: 9);

    expect(await repository.report(content, reason: ReportReason.wrong, note: ' Not true. '), 'Thank you.');
    verify(() => api.post(any(), body: {'reason': 'wrong', 'note': 'Not true.'})).called(1);

    await repository.report(content, reason: ReportReason.spam, note: '  ');
    verify(() => api.post(any(), body: {'reason': 'spam'})).called(1);
  });

  test('a second report of the same thing passes the failure on', () async {
    answerPost(
      '/products/red-roses/report/review/3',
      () => throw const BusinessRuleFailure(ErrorCode.alreadyReported, 'You have already reported this.'),
    );

    expect(
      repository.report((productSlug: 'red-roses', target: ReportTarget.review, id: 3), reason: ReportReason.other),
      throwsA(isA<BusinessRuleFailure>().having((f) => f.code, 'code', ErrorCode.alreadyReported)),
    );
  });
}
