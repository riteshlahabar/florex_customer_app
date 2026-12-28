import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/presentation/widgets/florex_field.dart';
import '../../../../core/presentation/widgets/florex_form.dart';
import '../../../../core/presentation/widgets/notice_strip.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/customer_fields.dart';
import '../otp_state.dart';
import 'otp_resend_row.dart';

/// The second step: the code from WhatsApp, as long as the server says it is.
class SignInCodeStep extends StatelessWidget {
  const SignInCodeStep({
    required this.formKey,
    required this.state,
    required this.code,
    required this.onVerify,
    required this.onResend,
    required this.onEditDetails,
    super.key,
  });

  final GlobalKey<FlorexFormState> formKey;
  final OtpState state;
  final TextEditingController code;
  final VoidCallback onVerify;
  final Future<void> Function() onResend;
  final VoidCallback onEditDetails;

  @override
  Widget build(BuildContext context) => FlorexForm(
    key: formKey,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (NoticeStrip.forFailure(state.formFailure) case final Widget notice) notice,
        FlorexField(
          label: 'One-time code',
          controller: code,
          isRequired: true,
          hint: '${state.codeLength}-digit code',
          helper: 'Open WhatsApp to see your code.',
          keyboardType: TextInputType.number,
          maxLength: state.codeLength,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          autofillHints: const [AutofillHints.oneTimeCode],
          textInputAction: TextInputAction.done,
          serverError: state.fieldError(CustomerFields.code),
          textAlign: TextAlign.center,
          style: AppText.h3.copyWith(letterSpacing: 6),
          onSubmitted: state.needsNewCode ? null : (_) => onVerify(),
          validator: (value) => value.length == state.codeLength ? null : 'The code is ${state.codeLength} digits.',
        ),
        const SizedBox(height: AppDimens.gapSm),
        PrimaryButton(
          label: state.needsNewCode ? 'ASK FOR A NEW CODE' : (state.isSignUp ? 'CREATE ACCOUNT' : 'VERIFY'),
          icon: Icons.arrow_forward,
          isBusy: state.isBusy,
          onPressed: state.needsNewCode ? null : onVerify,
        ),
        const SizedBox(height: AppDimens.gapSm),
        OtpResendRow(canResend: state.canResend, resendIn: state.resendIn, onResend: onResend),
        Center(
          child: LinkButton(
            label: state.isSignUp ? 'Change my number or details' : 'Use a different mobile number',
            onPressed: state.isBusy ? null : onEditDetails,
          ),
        ),
      ],
    ),
  );
}
