import 'package:flutter/material.dart';

import '../../error/failure.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_dimens.dart';
import '../../theme/app_text_styles.dart';

/// How a notice reads.
enum NoticeTone { info, success, warning, error }

/// The inline strip the design uses above a form or a list to say what went
/// wrong - or that something worked - without taking over the screen.
class NoticeStrip extends StatelessWidget {
  const NoticeStrip({
    required this.message,
    this.tone = NoticeTone.error,
    this.onDismiss,
    this.onRetry,
    this.retryLabel = 'Try again',
    super.key,
  });

  /// Builds the strip for a [Failure], or nothing when there is none.
  static Widget? forFailure(
    Failure? failure, {
    VoidCallback? onRetry,
    VoidCallback? onDismiss,
  }) {
    if (failure == null) return null;
    return NoticeStrip(
      message: failure.message,
      tone: failure is NetworkFailure ? NoticeTone.warning : NoticeTone.error,
      onRetry: onRetry,
      onDismiss: onDismiss,
    );
  }

  final String message;
  final NoticeTone tone;
  final VoidCallback? onDismiss;
  final VoidCallback? onRetry;
  final String retryLabel;

  @override
  Widget build(BuildContext context) {
    final (background, foreground, icon) = switch (tone) {
      NoticeTone.info => (AppColors.blushTint, AppColors.plum, Icons.info_outline),
      NoticeTone.success => (const Color(0xFFEFF7EB), AppColors.green, Icons.check_circle_outline),
      NoticeTone.warning => (AppColors.amberSurface, AppColors.amberInk, Icons.wifi_off_outlined),
      NoticeTone.error => (AppColors.noticeSurface, AppColors.noticeInk, Icons.error_outline),
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppDimens.radiusSm),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 15, color: foreground),
          const SizedBox(width: AppDimens.gapSm),
          Expanded(
            child: Text(
              message,
              style: AppText.bodySmall.copyWith(color: foreground),
            ),
          ),
          if (onRetry case final VoidCallback retry)
            TextButton(
              onPressed: retry,
              child: Text(
                retryLabel,
                style: AppText.link.copyWith(color: foreground),
              ),
            ),
          if (onDismiss case final VoidCallback dismiss)
            IconButton(
              onPressed: dismiss,
              icon: const Icon(Icons.close, size: 15),
              color: foreground,
              visualDensity: VisualDensity.compact,
              tooltip: 'Dismiss',
            ),
        ],
      ),
    );
  }
}
