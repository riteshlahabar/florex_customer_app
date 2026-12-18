import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../error/error_mapper.dart';
import '../../error/failure.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_dimens.dart';
import '../../theme/app_text_styles.dart';
import 'florex_buttons.dart';

/// Renders an [AsyncValue] as the design's loading, error and data states.
///
/// Every screen goes through this so a failed load always looks the same and
/// always offers a retry. Pass [skeleton] for a shape-matched placeholder; the
/// default is a centred spinner.
class AsyncView<T> extends StatelessWidget {
  const AsyncView({
    required this.value,
    required this.onRetry,
    required this.builder,
    this.skeleton,
    super.key,
  });

  final AsyncValue<T> value;
  final VoidCallback onRetry;
  final Widget Function(BuildContext context, T data) builder;
  final Widget? skeleton;

  @override
  Widget build(BuildContext context) => value.when(
        skipLoadingOnRefresh: true,
        // A reload means a dependency changed - above all the session. The
        // previous data may be another customer's, so show the spinner, not it.
        skipLoadingOnReload: false,
        loading: () => skeleton ?? const LoadingBlock(),
        error: (error, _) => FailureBlock(
          failure: const ErrorMapper().map(error),
          onRetry: onRetry,
        ),
        data: (data) => builder(context, data),
      );
}

/// The spinner used while a screen's first load is in flight.
class LoadingBlock extends StatelessWidget {
  const LoadingBlock({this.height = 240, super.key});

  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        child: const Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
}

/// A failed load: the message the server gave, and a way back.
class FailureBlock extends StatelessWidget {
  const FailureBlock({required this.failure, required this.onRetry, super.key});

  final Failure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimens.gutter,
          vertical: AppDimens.gapXxl,
        ),
        child: Column(
          children: [
            Icon(_icon, size: 34, color: AppColors.rose),
            const SizedBox(height: AppDimens.gapMd),
            Text(_title, style: AppText.h4, textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(failure.message, style: AppText.bodySmall, textAlign: TextAlign.center),
            const SizedBox(height: AppDimens.gapLg),
            SizedBox(
              width: 180,
              child: SecondaryButton(
                label: 'Try again',
                onPressed: onRetry,
                height: AppDimens.buttonHeightSm,
              ),
            ),
          ],
        ),
      );

  IconData get _icon => switch (failure) {
        NetworkFailure() => Icons.wifi_off_outlined,
        NotFoundFailure() => Icons.search_off_outlined,
        UnauthenticatedFailure() => Icons.lock_outline,
        _ => Icons.error_outline,
      };

  String get _title => switch (failure) {
        NetworkFailure() => 'No connection',
        NotFoundFailure() => 'Not found',
        UnauthenticatedFailure() => 'Please sign in',
        RateLimitedFailure() => 'Too many attempts',
        ServiceUnavailableFailure() => 'Not available yet',
        _ => 'Something went wrong',
      };
}

/// An empty list, with an optional way out of it.
class EmptyBlock extends StatelessWidget {
  const EmptyBlock({
    required this.title,
    required this.message,
    this.icon = Icons.local_florist_outlined,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final String title;
  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: AppDimens.gapLg, vertical: 30),
        decoration: BoxDecoration(
          color: AppColors.blushTint,
          borderRadius: BorderRadius.circular(AppDimens.radiusSm),
        ),
        child: Column(
          children: [
            Icon(icon, size: 32, color: AppColors.rose),
            const SizedBox(height: AppDimens.gapMd),
            Text(title, style: AppText.h4, textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(message, style: AppText.bodySmall, textAlign: TextAlign.center),
            if (actionLabel case final String label) ...[
              const SizedBox(height: AppDimens.gapLg),
              SizedBox(
                width: 200,
                child: PrimaryButton(
                  label: label,
                  onPressed: onAction,
                  height: AppDimens.buttonHeightSm,
                ),
              ),
            ],
          ],
        ),
      );
}
