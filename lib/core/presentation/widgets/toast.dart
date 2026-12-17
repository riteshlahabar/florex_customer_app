import 'package:flutter/material.dart';

import '../../error/failure.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';

/// The small dark toast the design shows above the bottom bar after an action
/// ("Added to cart", "Wishlist updated").
void showToast(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;

  messenger
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(milliseconds: 1800),
        width: null,
      ),
    );
}

/// Reports a failed action without taking the screen away: the same toast in
/// the error colour, carrying the server's message.
void showFailureToast(BuildContext context, Failure failure) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;

  messenger
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        backgroundColor: AppColors.noticeInk,
        duration: const Duration(seconds: 3),
        content: Row(
          children: [
            const Icon(Icons.error_outline, size: 15, color: AppColors.card),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                failure.message,
                style: AppText.caption.copyWith(color: AppColors.card),
              ),
            ),
          ],
        ),
      ),
    );
}

/// Shows [failure] as a toast when an action returned one, or [successMessage]
/// when it did not. Returns true when the action succeeded.
bool reportMutation(
  BuildContext context,
  Failure? failure, {
  String? successMessage,
}) {
  if (failure != null) {
    showFailureToast(context, failure);
    return false;
  }
  if (successMessage != null) showToast(context, successMessage);
  return true;
}
