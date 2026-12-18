import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/presentation/widgets/checkout_hero.dart';
import '../../../../core/presentation/widgets/florex_app_bar.dart';
import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/presentation/widgets/florex_field.dart';
import '../../../../core/presentation/widgets/florex_form.dart';
import '../../../../core/presentation/widgets/notice_strip.dart';
import '../../../../core/presentation/widgets/toast.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../review_form_view_model.dart';
import '../widgets/star_rating_field.dart';

/// What the customer is told once a review is in: it is moderated, so not live.
const reviewThanksMessage = 'Thanks! Your review will appear after it is checked.';

/// What a second review of the same product is answered with.
const reviewDuplicateMessage = 'You have already reviewed this product. Thank you!';

/// Writing a review: a 1-5 star rating (required) and an optional comment.
///
/// The API takes `rating` and `body` only - there is no title. Rules mirror
/// the server's: a comment, when given, is 4 to 2,000 characters.
class ReviewFormScreen extends ConsumerStatefulWidget {
  const ReviewFormScreen({required this.productSlug, this.productName, super.key});

  final String productSlug;
  final String? productName;

  @override
  ConsumerState<ReviewFormScreen> createState() => _ReviewFormScreenState();
}

class _ReviewFormScreenState extends ConsumerState<ReviewFormScreen> {
  final _form = GlobalKey<FlorexFormState>();
  final _rating = ValueNotifier<int>(0);
  final _body = TextEditingController();

  @override
  void dispose() {
    _rating.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final provider = reviewFormViewModelProvider(widget.productSlug);
    final viewModel = ref.read(provider.notifier);
    if (ref.read(provider).failure != null) {
      viewModel.clearFailure();
      // The fields must let go of the server's last messages before they validate.
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
    }
    if (!_form.currentState!.validateAndReveal()) return;

    final failure = await viewModel.submit(rating: _rating.value, body: _body.text);
    if (!mounted) return;

    if (failure == null || isDuplicateReview(failure)) {
      showToast(context, failure == null ? reviewThanksMessage : reviewDuplicateMessage);
      _close();
    } else if (failure is ValidationFailure) {
      // Re-run validation so the server's per-field messages appear inline,
      // once the fields have been rebuilt with them.
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      _form.currentState!.validateAndReveal();
    }
  }

  void _close() => context.canPop() ? context.pop() : context.go(Routes.productOf(widget.productSlug));

  @override
  Widget build(BuildContext context) {
    final saving = ref.watch(reviewFormViewModelProvider(widget.productSlug));

    return Scaffold(
      appBar: const FlorexTitleBar(title: 'Write a review'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 17, 16, 30),
        children: [
          CheckoutHero(
            kicker: 'Your review',
            title: widget.productName ?? 'Tell us about your flowers',
            intro: 'Reviews are checked by FLOREX before they appear on the product page.',
          ),
          const SizedBox(height: 17),
          FlorexForm(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (NoticeStrip.forFailure(saving.formFailure) case final Widget notice) notice,
                StarRatingField(
                  label: 'Your rating',
                  controller: _rating,
                  serverError: saving.errorFor(ReviewFields.rating),
                ),
                FlorexField(
                  label: 'Your review (optional)',
                  controller: _body,
                  hint: 'What did you like about these flowers?',
                  maxLines: 5,
                  maxLength: 2000,
                  keyboardType: TextInputType.multiline,
                  serverError: saving.errorFor(ReviewFields.body),
                  validator: _validateBody,
                ),
                Text('Up to 2,000 characters.', style: AppText.micro),
                const SizedBox(height: AppDimens.gapLg),
                PrimaryButton(
                  label: 'Submit review',
                  icon: Icons.check,
                  isBusy: saving.isSaving,
                  onPressed: saving.isSaving ? null : _submit,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The comment is optional; when given it follows the server's rule.
String? _validateBody(String value) {
  if (value.isEmpty) return null;
  return value.length < 4 ? 'Please write at least a few words.' : null;
}
