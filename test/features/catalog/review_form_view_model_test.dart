import 'package:customer_florex_app/core/error/error_code.dart';
import 'package:customer_florex_app/core/error/failure.dart';
import 'package:customer_florex_app/features/auth/presentation/session_view_model.dart';
import 'package:customer_florex_app/features/catalog/domain/review_repository.dart';
import 'package:customer_florex_app/features/catalog/presentation/catalog_providers.dart';
import 'package:customer_florex_app/features/catalog/presentation/review_form_view_model.dart';
import 'package:customer_florex_app/features/catalog/presentation/submitted_reviews.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockReviews extends Mock implements ReviewRepository {}

/// Writing a review: busy and failure state live in the view-model.
void main() {
  late _MockReviews reviews;
  late ProviderContainer container;

  const slug = 'red-roses';

  setUp(() {
    reviews = _MockReviews();
    container = ProviderContainer.test(overrides: [
      reviewRepositoryProvider.overrideWithValue(reviews),
      sessionKeyProvider.overrideWithValue(1),
    ]);
  });

  ReviewFormViewModel viewModel() => container.read(reviewFormViewModelProvider(slug).notifier);

  void answer(Future<void> Function() result) =>
      when(() => reviews.submit(slug, rating: any(named: 'rating'), body: any(named: 'body')))
          .thenAnswer((_) => result());

  test('a submitted review is sent with its rating and comment and marks the product reviewed', () async {
    answer(() async {});
    // Kept alive the way the form screen keeps it, by watching it.
    container.listen(reviewFormViewModelProvider(slug), (_, _) {});

    final busy = viewModel().submit(rating: 4, body: 'Lovely and fresh');
    expect(container.read(reviewFormViewModelProvider(slug)).isSaving, isTrue);

    expect(await busy, isNull);
    verify(() => reviews.submit(slug, rating: 4, body: 'Lovely and fresh')).called(1);
    expect(container.read(reviewFormViewModelProvider(slug)).isSaving, isFalse);
    expect(container.read(submittedReviewsProvider), {slug});
  });

  test('without a rating nothing is sent and the rating field carries the message', () async {
    container.listen(reviewFormViewModelProvider(slug), (_, _) {});

    final failure = await viewModel().submit(rating: 0);

    expect(failure, isA<ValidationFailure>());
    expect(container.read(reviewFormViewModelProvider(slug)).errorFor(ReviewFields.rating), 'Please choose a rating.');
    verifyNever(() => reviews.submit(any(), rating: any(named: 'rating'), body: any(named: 'body')));
  });

  test('server field errors land on their fields and the product is not marked', () async {
    answer(() async => throw const ValidationFailure('Check the form.', fieldErrors: {
          'body': ['Please write at least a few words.'],
        }));
    container.listen(reviewFormViewModelProvider(slug), (_, _) {});

    await viewModel().submit(rating: 5, body: 'ok');

    final state = container.read(reviewFormViewModelProvider(slug));
    expect(state.errorFor(ReviewFields.body), 'Please write at least a few words.');
    expect(state.formFailure, isNull);
    expect(container.read(submittedReviewsProvider), isEmpty);
  });

  test('a rating the server refuses is shown on the rating field', () async {
    answer(() async => throw const BusinessRuleFailure(ErrorCode.invalidReviewRating, 'A rating is 1 to 5.'));
    container.listen(reviewFormViewModelProvider(slug), (_, _) {});

    await viewModel().submit(rating: 5);

    expect(container.read(reviewFormViewModelProvider(slug)).errorFor(ReviewFields.rating), 'A rating is 1 to 5.');
  });

  test('a duplicate is reported, not kept as a form error, and marks the product reviewed', () async {
    answer(() async => throw const BusinessRuleFailure(ErrorCode.reviewAlreadySubmitted, 'Already reviewed.'));
    container.listen(reviewFormViewModelProvider(slug), (_, _) {});

    final failure = await viewModel().submit(rating: 3);

    expect(isDuplicateReview(failure), isTrue);
    expect(container.read(reviewFormViewModelProvider(slug)).failure, isNull);
    expect(container.read(submittedReviewsProvider), {slug});
  });
}
