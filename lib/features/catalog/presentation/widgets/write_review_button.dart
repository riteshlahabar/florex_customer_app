import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/presentation/widgets/toast.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../auth/presentation/session_view_model.dart';
import '../../domain/review.dart';
import '../submitted_reviews.dart';

/// "Write a review" for one product, on the product page and on each line of
/// a delivered order.
///
/// A guest is sent to sign-in; signing in pops back here and the form opens.
/// Once this customer has reviewed the product it is disabled and says so.
class WriteReviewButton extends ConsumerWidget {
  const WriteReviewButton({
    required this.productSlug,
    this.productName,
    this.reviewedLabel,
    this.isCompact = false,
    super.key,
  });

  final String productSlug;
  final String? productName;

  /// What to show, disabled, when the server says this customer has already
  /// reviewed the product; null means it does not. A review sent in this
  /// session still reads "Review submitted" without waiting for the server.
  final String? reviewedLabel;

  /// The label for the product page's `my_review_status`. A rejected review
  /// reads as reviewed: the server takes one review per product.
  static String? labelFor(MyReviewStatus? status) => switch (status) {
        null => null,
        MyReviewStatus.pending => 'Review submitted',
        MyReviewStatus.approved || MyReviewStatus.rejected => 'You reviewed this product',
      };

  /// The small card button, for an order line; otherwise a full-width one.
  final bool isCompact;

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final router = GoRouter.of(context);
    final form = Routes.reviewOf(productSlug, productName: productName);
    if (ref.read(isSignedInProvider)) {
      await router.push(form);
      return;
    }

    showToast(context, 'Please sign in to write a review.');
    await router.push(Routes.signIn);
    if (context.mounted && ref.read(isSignedInProvider)) await router.push(form);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSentNow = ref.watch(submittedReviewsProvider).contains(productSlug);
    final label = reviewedLabel ?? (isSentNow ? 'Review submitted' : 'Write a review');
    final isSubmitted = reviewedLabel != null || isSentNow;
    final onPressed = isSubmitted ? null : () => _open(context, ref);

    return isCompact
        ? CardActionButton(label: label, onPressed: onPressed)
        : SecondaryButton(
            label: label,
            icon: isSubmitted ? Icons.check : Icons.rate_review_outlined,
            onPressed: onPressed,
          );
  }
}
