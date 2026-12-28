import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';

/// The resend control and its countdown.
///
/// Disabled until the server's own cooldown has elapsed, so the button cannot
/// offer something the backend is about to refuse.
class OtpResendRow extends StatelessWidget {
  const OtpResendRow({required this.canResend, required this.resendIn, required this.onResend, super.key});

  final bool canResend;

  /// Seconds left before another code may be asked for.
  final int resendIn;
  final Future<void> Function() onResend;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      SecondaryButton(
        label: 'SEND ANOTHER CODE',
        height: AppDimens.buttonHeightSm,
        onPressed: canResend ? onResend : null,
      ),
      if (resendIn > 0)
        Padding(
          padding: const EdgeInsets.only(top: AppDimens.gapXs),
          child: Text(
            'You can ask for another code in ${resendIn}s.',
            style: AppText.micro.copyWith(color: AppColors.muted),
            textAlign: TextAlign.center,
          ),
        ),
    ],
  );
}
