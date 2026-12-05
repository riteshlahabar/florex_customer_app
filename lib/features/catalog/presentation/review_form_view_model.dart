import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/failure.dart';
import '../../../core/presentation/mutation.dart';
import 'catalog_providers.dart';

/// Writing a review for one product. The review is moderated, so success
/// means "received", not "published".
class ReviewFormViewModel extends Notifier<bool> {
  ReviewFormViewModel(this.productSlug);

  final String productSlug;

  /// State: true while submitting.
  @override
  bool build() => false;

  Future<Failure?> submit({required int rating, String? body}) async {
    if (rating < 1 || rating > 5) {
      return const ValidationFailure('Choose a rating from 1 to 5 stars.', fieldErrors: {
        'rating': ['Choose a rating from 1 to 5 stars.'],
      });
    }
    state = true;
    final failure = await runMutation(
      () => ref.read(reviewRepositoryProvider).submit(productSlug, rating: rating, body: body),
    );
    if (ref.mounted) state = false;
    return failure;
  }
}

final reviewFormViewModelProvider =
    NotifierProvider.autoDispose.family<ReviewFormViewModel, bool, String>(ReviewFormViewModel.new);
