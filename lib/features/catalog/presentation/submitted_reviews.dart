import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/session_view_model.dart';

/// The products this customer has reviewed in this session, by slug, so every
/// "Write a review" button for one of them reads "Review submitted".
///
/// The server says so too (`my_review_status`, an order item's
/// `is_reviewed`), but only on the next fetch; this is the instant update: a
/// review the app just sent, or the server's answer that one already exists.
/// Dropped when the session changes, so one customer's list never shows for
/// another.
class SubmittedReviews extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    ref.watch(sessionKeyProvider);
    return const {};
  }

  void markSubmitted(String productSlug) {
    if (!state.contains(productSlug)) state = {...state, productSlug};
  }
}

final submittedReviewsProvider = NotifierProvider<SubmittedReviews, Set<String>>(SubmittedReviews.new);
