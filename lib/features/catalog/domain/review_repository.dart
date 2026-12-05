import '../../../core/network/api_response.dart';
import 'review.dart';

/// Reading and writing product reviews.
abstract interface class ReviewRepository {
  Future<Paged<Review>> reviews(String productSlug, {int page = 1});

  /// The review is held for moderation; it is not visible straight away.
  Future<void> submit(String productSlug, {required int rating, String? body});
}
