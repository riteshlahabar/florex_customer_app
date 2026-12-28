import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/presentation/widgets/florex_field.dart';
import '../../../../core/presentation/widgets/florex_form.dart';
import '../../../../core/presentation/widgets/notice_strip.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../account_deletion_state.dart';
import 'otp_resend_row.dart';

/// "Send code", then the code and the button that deletes the account.
class DeletionCodeStep extends StatelessWidget {
  const DeletionCodeStep({
    required this.formKey,
    required this.state,
    required this.code,
    required this.phone,
    required this.onSendCode,
    required this.onDelete,
    required this.onOpenOrders,
    super.key,
  });

  final GlobalKey<FlorexFormState> formKey;
  final AccountDeletionState state;
  final TextEditingController code;

  /// Where the code goes. Shown only: the server uses the account's own.
  final String? phone;
  final Future<void> Function() onSendCode;
  final VoidCallback onDelete;
  final VoidCallback onOpenOrders;

  @override
  Widget build(BuildContext context) => FlorexForm(
    key: formKey,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (NoticeStrip.forFailure(state.formFailure) case final Widget notice) notice,
        if (state.hasOpenOrders) ...[
          SecondaryButton(label: 'SEE MY ORDERS', height: AppDimens.buttonHeightSm, onPressed: onOpenOrders),
          const SizedBox(height: AppDimens.gapMd),
        ],
        if (state.isCodeSent) ..._codeEntry() else ..._sendCode(),
      ],
    ),
  );

  List<Widget> _sendCode() => [
    Text('To make sure it is you, we send a code on WhatsApp to $_number.', style: AppText.bodySmall),
    const SizedBox(height: AppDimens.gapMd),
    PrimaryButton(label: 'SEND CODE', isBusy: state.isBusy, onPressed: state.canSendCode ? onSendCode : null),
    if (state.resendIn > 0) ...[
      const SizedBox(height: AppDimens.gapXs),
      Text(
        'You can ask for a code in ${state.resendIn}s.',
        style: AppText.micro,
        textAlign: TextAlign.center,
      ),
    ],
  ];

  List<Widget> _codeEntry() => [
    FlorexField(
      label: 'One-time code',
      controller: code,
      isRequired: true,
      hint: '${state.codeLength}-digit code',
      helper: 'Sent on WhatsApp to $_number. It is valid for ${state.expiresIn.inMinutes} minutes.',
      keyboardType: TextInputType.number,
      maxLength: state.codeLength,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      autofillHints: const [AutofillHints.oneTimeCode],
      textInputAction: TextInputAction.done,
      serverError: state.codeError,
      textAlign: TextAlign.center,
      style: AppText.h3.copyWith(letterSpacing: 6),
      validator: (value) => value.length == state.codeLength ? null : 'The code is ${state.codeLength} digits.',
    ),
    const SizedBox(height: AppDimens.gapSm),
    PrimaryButton(
      label: state.hasLiveCode ? 'DELETE MY ACCOUNT' : 'ASK FOR A NEW CODE',
      isBusy: state.isBusy,
      onPressed: state.canDelete ? onDelete : null,
    ),
    const SizedBox(height: AppDimens.gapSm),
    OtpResendRow(canResend: state.canSendCode, resendIn: state.resendIn, onResend: onSendCode),
  ];

  String get _number => phone ?? 'your number';
}
