import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/presentation/widgets/florex_field.dart';
import '../../../../core/presentation/widgets/florex_form.dart';
import '../../../../core/presentation/widgets/notice_strip.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/types/mobile_number.dart';
import '../../domain/customer_fields.dart';
import '../business_details_controller.dart';
import '../otp_state.dart';
import 'customer_fields.dart';

/// The first step: the mobile number, and for a sign-up everything FLOREX
/// asks a new customer.
class SignInDetailsStep extends StatelessWidget {
  const SignInDetailsStep({
    required this.formKey,
    required this.state,
    required this.phone,
    required this.name,
    required this.email,
    required this.business,
    required this.onSubmit,
    required this.onSwitchMode,
    required this.onHelp,
    super.key,
  });

  final GlobalKey<FlorexFormState> formKey;
  final OtpState state;
  final TextEditingController phone;
  final TextEditingController name;
  final TextEditingController email;
  final BusinessDetailsController business;
  final VoidCallback onSubmit;

  /// To the other of sign-in and sign-up.
  final VoidCallback onSwitchMode;
  final VoidCallback onHelp;

  @override
  Widget build(BuildContext context) => FlorexForm(
    key: formKey,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (NoticeStrip.forFailure(state.formFailure) case final Widget notice) notice,
        if (state.isSignUp) FullNameField(controller: name, errorOf: state.fieldError),
        FlorexField(
          label: 'Mobile number',
          controller: phone,
          isRequired: true,
          hint: '10-digit mobile number',
          helper: 'We send your one-time code to this number on WhatsApp.',
          // Room for a pasted "+91 98765 43210"; the server takes it too.
          maxLength: 16,
          keyboardType: TextInputType.phone,
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+\- ]'))],
          textInputAction: state.isSignUp ? TextInputAction.next : TextInputAction.done,
          autofillHints: const [AutofillHints.telephoneNumber],
          serverError: state.fieldError(CustomerFields.phone),
          onSubmitted: state.isSignUp ? null : (_) => onSubmit(),
          validator: (value) =>
              MobileNumber.isValid(value) ? null : 'Enter a valid 10-digit Indian mobile number.',
        ),
        if (state.isSignUp) ...[
          EmailField(controller: email, errorOf: state.fieldError),
          BusinessFields(controller: business, errorOf: state.fieldError),
        ],
        const SizedBox(height: AppDimens.gapSm),
        PrimaryButton(
          // With a good code in hand nothing is sent again.
          label: state.heldCode == null ? 'SEND CODE ON WHATSAPP' : 'CREATE ACCOUNT',
          icon: Icons.arrow_forward,
          isBusy: state.isBusy,
          onPressed: onSubmit,
        ),
        const SizedBox(height: AppDimens.gapMd),
        Center(
          child: LinkButton(
            label: state.isSignUp ? 'Already have an account? Sign in' : 'New to FLOREX? Create an account',
            onPressed: state.isBusy ? null : onSwitchMode,
          ),
        ),
        Center(
          child: LinkButton(label: 'Trouble signing in?', onPressed: onHelp),
        ),
      ],
    ),
  );
}
