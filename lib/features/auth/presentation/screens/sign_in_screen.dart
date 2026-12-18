import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/presentation/widgets/florex_app_bar.dart';
import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/presentation/widgets/florex_field.dart';
import '../../../../core/presentation/widgets/florex_form.dart';
import '../../../../core/presentation/widgets/notice_strip.dart';
import '../../../../core/presentation/widgets/section_heading.dart';
import '../../../../core/presentation/widgets/toast.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../domain/sign_in_mode.dart';
import '../otp_view_model.dart';
import '../widgets/otp_resend_row.dart';

/// Login or sign-up: an email address (and, for sign-up, a name), then the
/// code FLOREX emails to it.
///
/// Login asks for the code only. If the address turns out to have no account,
/// the code step asks for a name and the same code creates one.
///
/// The address is held by [OtpViewModel] between the steps and is never a
/// field on the code step: a code only proves ownership of the address it was
/// sent to, so an editable one would prove nothing.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({this.mode = SignInMode.login, super.key});

  final SignInMode mode;

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _emailForm = GlobalKey<FlorexFormState>();
  final _codeForm = GlobalKey<FlorexFormState>();
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _name = TextEditingController();

  bool get _isSignup => widget.mode == SignInMode.signup;

  @override
  void initState() {
    super.initState();
    // A server message on a field wins over its local validator, so it must
    // go once the customer edits that field - otherwise "enter your name"
    // would keep refusing the name they have just typed.
    _name.addListener(() => _clearServerError('name'));
    _code.addListener(() => _clearServerError('code'));
  }

  void _clearServerError(String field) {
    if (ref.read(otpViewModelProvider).fieldError(field) != null) {
      ref.read(otpViewModelProvider.notifier).clearFailure();
    }
  }

  @override
  void dispose() {
    for (final controller in [_email, _code, _name]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _send() async {
    if (!_emailForm.currentState!.validateAndReveal()) return;
    await ref.read(otpViewModelProvider.notifier).sendCode(_email.text, mode: widget.mode, name: _name.text);
    _revealServerErrors(_emailForm);
  }

  Future<void> _verify() async {
    if (!_codeForm.currentState!.validateAndReveal()) return;
    await ref.read(otpViewModelProvider.notifier).verify(_code.text, name: _name.text);
    _revealServerErrors(_codeForm);
  }

  Future<void> _resend() async {
    await ref.read(otpViewModelProvider.notifier).resend();
    if (!mounted) return;
    final state = ref.read(otpViewModelProvider);
    if (state.failure == null) {
      _code.clear();
      showToast(context, 'A new code is on its way to ${state.email}.');
    }
  }

  /// Re-runs validation so a per-field message from the server lands on the
  /// field it belongs to, the same way the address book form does it.
  void _revealServerErrors(GlobalKey<FlorexFormState> form) {
    if (!mounted) return;
    if (ref.read(otpViewModelProvider).failure != null) form.currentState?.validateAndReveal();
  }

  void _useAnotherAddress() {
    _code.clear();
    ref.read(otpViewModelProvider.notifier).restart();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(otpViewModelProvider);

    /*
     | Leaving on sign-in, not during build: the router sends a guest here from
     | whatever they were trying to reach, so popping returns them to it and
     | home is the fallback for someone who opened sign-in directly.
     */
    ref.listen(otpViewModelProvider, (previous, next) {
      if (next.step != OtpStep.done || previous?.step == OtpStep.done) return;
      showToast(context, next.mode == SignInMode.signup || next.askName ? 'Welcome to FLOREX!' : 'You are signed in.');
      context.canPop() ? context.pop() : context.go(Routes.home);
    });

    final onEmailStep = state.step == OtpStep.enterEmail;

    return Scaffold(
      appBar: FlorexTitleBar(title: _isSignup ? 'Create account' : 'Sign in'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppDimens.gutter, 18, AppDimens.gutter, AppDimens.gapXl),
        children: [
          PageHeading(
            kicker: onEmailStep ? (_isSignup ? 'Join FLOREX' : 'Your flower exchange') : 'Almost there',
            title: onEmailStep ? (_isSignup ? 'Create your account' : 'Welcome back') : 'Check your email',
            intro: onEmailStep
                ? (_isSignup
                      ? 'Tell us your name and email address. We will email you a one-time code.'
                      : 'Sign in with your email address. We will email you a one-time code.')
                : 'We emailed a ${state.codeLength}-digit code to ${state.email}. '
                      'It is valid for ${state.expiresIn.inMinutes} minutes.',
          ),
          if (onEmailStep) _emailStep(state) else _codeStep(state),
        ],
      ),
    );
  }

  Widget _emailStep(OtpState state) {
    final fieldFailure = state.fieldError('email') ?? state.fieldError('name');

    return FlorexForm(
      key: _emailForm,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // A whole-form failure only: a per-field one is already inline.
          if (NoticeStrip.forFailure(fieldFailure == null ? state.failure : null) case final Widget notice) notice,
          if (_isSignup) _nameField(state, onSubmitted: null),
          FlorexField(
            label: 'Email address',
            controller: _email,
            isRequired: true,
            hint: 'you@example.com',
            helper: 'No password needed - just the code we email you.',
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.email],
            serverError: state.fieldError('email'),
            onSubmitted: (_) => _send(),
            validator: (value) => value.contains('@') ? null : 'Enter a valid email address, like you@example.com.',
          ),
          const SizedBox(height: AppDimens.gapSm),
          PrimaryButton(label: 'SEND CODE', icon: Icons.arrow_forward, isBusy: state.isBusy, onPressed: _send),
          const SizedBox(height: AppDimens.gapMd),
          Center(
            child: LinkButton(
              label: _isSignup ? 'Already have an account? Sign in' : 'New to FLOREX? Create an account',
              onPressed: () => context.pushReplacement(_isSignup ? Routes.signIn : Routes.signUp),
            ),
          ),
          Center(
            child: LinkButton(label: 'Trouble signing in?', onPressed: () => context.push(Routes.signInHelp)),
          ),
        ],
      ),
    );
  }

  Widget _codeStep(OtpState state) => FlorexForm(
    key: _codeForm,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (NoticeStrip.forFailure(
              state.fieldError('code') == null && state.fieldError('name') == null ? state.failure : null,
            )
            case final Widget notice)
          notice,
        FlorexField(
          label: 'One-time code',
          controller: _code,
          isRequired: true,
          hint: '${state.codeLength}-digit code',
          helper: 'Check your spam folder if it is not in your inbox.',
          keyboardType: TextInputType.number,
          maxLength: state.codeLength,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          autofillHints: const [AutofillHints.oneTimeCode],
          textInputAction: state.askName ? TextInputAction.next : TextInputAction.done,
          serverError: state.fieldError('code'),
          textAlign: TextAlign.center,
          style: AppText.h3.copyWith(letterSpacing: 6),
          onSubmitted: state.askName ? null : (_) => _verify(),
          validator: (value) => value.length == state.codeLength ? null : 'The code is ${state.codeLength} digits.',
        ),
        // Only when a login found no account: the same code signs up.
        if (state.askName) _nameField(state, onSubmitted: (_) => _verify()),
        const SizedBox(height: AppDimens.gapSm),
        PrimaryButton(
          label: state.needsNewCode
              ? 'ENTER A NEW CODE'
              : (state.askName || state.mode == SignInMode.signup ? 'CREATE ACCOUNT' : 'VERIFY'),
          icon: Icons.arrow_forward,
          isBusy: state.isBusy,
          onPressed: state.needsNewCode ? null : _verify,
        ),
        const SizedBox(height: AppDimens.gapSm),
        OtpResendRow(state: state, onResend: _resend),
        Center(
          child: LinkButton(
            label: 'Use a different email address',
            onPressed: state.isBusy ? null : _useAnotherAddress,
          ),
        ),
      ],
    ),
  );

  Widget _nameField(OtpState state, {required ValueChanged<String>? onSubmitted}) => FlorexField(
    label: 'Your name',
    controller: _name,
    isRequired: true,
    hint: 'Your full name',
    textInputAction: onSubmitted == null ? TextInputAction.next : TextInputAction.done,
    autofillHints: const [AutofillHints.name],
    serverError: state.fieldError('name'),
    onSubmitted: onSubmitted,
    validator: (value) => value.trim().length >= 2 ? null : 'Please enter your name.',
  );
}
