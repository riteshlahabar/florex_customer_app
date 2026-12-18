import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/error_code.dart';
import '../../../core/error/failure.dart';
import '../../../core/presentation/form_save_state.dart';
import '../../../core/presentation/mutation.dart';
import 'catalog_providers.dart';
import 'submitted_reviews.dart';

/// The two review fields, named as the API names them, so a server 422 lands
/// on the field it is about.
abstract final class ReviewFields {
  static const rating = 'rating';
  static const body = 'body';
}

/// True when the server says this customer has already reviewed the product.
bool isDuplicateReview(Failure? failure) =>
    failure is BusinessRuleFailure && failure.code == ErrorCode.reviewAlreadySubmitted;

/// Writing a review for one product. The review is moderated, so success
/// means "received", not "published".
///
/// State is the form's save: busy while it travels, then the last failure,
/// whose per-field messages the form shows on the rating and the comment.
class ReviewFormViewModel extends Notifier<FormSaveState> {
  ReviewFormViewModel(this.productSlug);

  final String productSlug;

  @override
  FormSaveState build() => const FormSaveState();

  /// Sends the review. Returns null on success, else the failure; a duplicate
  /// is returned too, and also marks the product as reviewed.
  Future<Failure?> submit({required int rating, String? body}) async {
    if (state.isSaving) return null;
    if (rating < 1 || rating > 5) {
      const failure = ValidationFailure('Please choose a rating.', fieldErrors: {
        ReviewFields.rating: ['Please choose a rating.'],
      });
      state = const FormSaveState(failure: failure);
      return failure;
    }

    state = const FormSaveState(isSaving: true);
    final failure = _onFields(await runMutation(
      () => ref.read(reviewRepositoryProvider).submit(productSlug, rating: rating, body: body),
    ));
    if (!ref.mounted) return failure;

    if (failure == null || isDuplicateReview(failure)) {
      ref.read(submittedReviewsProvider.notifier).markSubmitted(productSlug);
    }
    // A duplicate is answered with a message and the form closes, so it is
    // not kept as a form error.
    state = FormSaveState(failure: isDuplicateReview(failure) ? null : failure);
    return failure;
  }

  /// Drops the server's last messages before the form validates again.
  void clearFailure() {
    if (state.failure != null) state = const FormSaveState();
  }

  /// The server's own range check is about the rating field.
  Failure? _onFields(Failure? failure) => switch (failure) {
        BusinessRuleFailure(code: ErrorCode.invalidReviewRating, :final message) =>
          ValidationFailure(message, fieldErrors: {
            ReviewFields.rating: [message],
          }),
        _ => failure,
      };
}

final reviewFormViewModelProvider =
    NotifierProvider.autoDispose.family<ReviewFormViewModel, FormSaveState, String>(ReviewFormViewModel.new);
