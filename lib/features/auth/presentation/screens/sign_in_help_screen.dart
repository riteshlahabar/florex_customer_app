import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/presentation/widgets/florex_app_bar.dart';
import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/presentation/widgets/panels.dart';
import '../../../../core/presentation/widgets/section_heading.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';

/// What the mockup called "Forgot password".
///
/// There is no password to forget: FLOREX sends a one-time code on WhatsApp and
/// the mobile number is the identity. So this answers the questions a customer actually
/// arrives with - the code has not come, or it will not work - instead of
/// offering a reset for a credential that does not exist.
class SignInHelpScreen extends StatelessWidget {
  const SignInHelpScreen({super.key});

  static const _answers = <(String, String)>[
    (
      'The code has not arrived',
      'The code comes as a WhatsApp message, not an SMS, so the number must be on WhatsApp '
          'and your phone must be online. If nothing has arrived after a minute, '
          'ask for another code from the sign-in screen.',
    ),
    (
      'It says the code is not right',
      'Codes are single use, and asking for a new one retires the old one. '
          'Make sure you are typing the code from the latest WhatsApp message.',
    ),
    (
      'It says the code has expired',
      'A code is only valid for a few minutes. Ask for a new one and enter it straight away.',
    ),
    (
      'I typed the wrong number',
      'Go back, choose "Use a different mobile number" and start again. '
          'Nothing is created until a code is verified.',
    ),
    (
      'I have forgotten my password',
      'FLOREX accounts have no password at all. Your mobile number is your account, '
          'and the code we send on WhatsApp is how you sign in.',
    ),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const FlorexTitleBar(title: 'Trouble signing in'),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(AppDimens.gutter, 18, AppDimens.gutter, AppDimens.gapXl),
      children: [
        const PageHeading(
          kicker: 'Need a hand',
          title: 'Signing in',
          intro: 'No passwords here - just the code we send on WhatsApp.',
        ),
        for (final (question, answer) in _answers)
          Padding(
            padding: const EdgeInsets.only(bottom: AppDimens.gapMd),
            child: FlorexCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(question, style: AppText.h4),
                  const SizedBox(height: AppDimens.gapSm),
                  Text(answer, style: AppText.bodySmall),
                ],
              ),
            ),
          ),
        const SizedBox(height: AppDimens.gapSm),
        PrimaryButton(
          label: 'BACK TO SIGN IN',
          onPressed: () => context.canPop() ? context.pop() : context.go(Routes.signIn),
        ),
      ],
    ),
  );
}
