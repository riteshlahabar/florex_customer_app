import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/presentation/widgets/florex_app_bar.dart';
import '../../../../core/presentation/widgets/florex_form.dart';
import '../../../../core/presentation/widgets/section_heading.dart';
import '../../../../core/presentation/widgets/toast.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/types/mobile_number.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../app/presentation/router/guarded_routes.dart';
import '../../../app/presentation/router/navigation.dart';
import '../../domain/sign_in_mode.dart';
import '../../domain/sign_up_details.dart';
import '../business_details_controller.dart';
import '../otp_state.dart';
import '../otp_view_model.dart';
import '../price_access_providers.dart';
import '../widgets/sign_in_code_step.dart';
import '../widgets/sign_in_details_step.dart';

/// Login or sign-up: a mobile number (and, for sign-up, the customer's
/// details), then the code FLOREX sends to it on WhatsApp.
///
/// A login whose number has no account comes back to the first step, now asking
/// for the details; the code already typed then creates the account.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({this.mode = SignInMode.login, this.returnTo, super.key});

  final SignInMode mode;

  /// The page a guest was sent here from, when it needs a session. Without it
  /// signing in goes back to the page underneath.
  final String? returnTo;

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _detailsForm = GlobalKey<FlorexFormState>();
  final _codeForm = GlobalKey<FlorexFormState>();
  final _phone = TextEditingController();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _business = BusinessDetailsController();
  final _code = TextEditingController();

  OtpViewModel get _viewModel => ref.read(otpViewModelProvider(widget.mode).notifier);
  OtpState get _state => ref.read(otpViewModelProvider(widget.mode));

  @override
  void dispose() {
    for (final controller in [_phone, _name, _email, _code]) {
      controller.dispose();
    }
    _business.dispose();
    super.dispose();
  }

  Future<void> _submitDetails() async {
    if (!_detailsForm.currentState!.validateAndReveal()) return;
    final business = _business.value;
    await _viewModel.submitDetails(
      _phone.text,
      signUp: _state.isSignUp && business != null
          ? SignUpDetails(name: _name.text, email: _email.text, business: business)
          : null,
    );
    await _revealServerErrors();
  }

  Future<void> _verify() async {
    if (!_codeForm.currentState!.validateAndReveal()) return;
    await _viewModel.verify(_code.text);
    await _revealServerErrors();
  }

  Future<void> _resend() async {
    await _viewModel.resend();
    if (!mounted || _state.failure != null) return;
    _code.clear();
    showToast(context, 'A new code is on its way to you on WhatsApp.');
  }

  /// Scrolls to the field the server refused - on whichever step it is, once
  /// that step has been built with the message.
  Future<void> _revealServerErrors() async {
    if (!mounted) return;
    final state = _state;
    if (state.failure == null || state.formFailure != null) return;
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    (state.step == OtpStep.enterCode ? _codeForm : _detailsForm).currentState?.validateAndReveal();
  }

  void _editDetails() {
    _code.clear();
    _viewModel.editDetails();
  }

  /// To the other of sign-in and sign-up. A login that had become a sign-up is
  /// already on the sign-in page, so it only starts again.
  void _switchMode() {
    if (_state.mode != widget.mode) {
      _code.clear();
      return _viewModel.restart();
    }
    context.pushReplacement(signInLocation(signUp: !_state.isSignUp, returnTo: widget.returnTo));
  }

  /// On to where the customer was going, or back where they came from. A new
  /// customer sees first that FLOREX has to approve the account.
  void _leave({required bool isSignUp}) {
    final needsApproval = !ref.read(priceAccessProvider).isOpen;
    showToast(context, isSignUp && needsApproval ? 'Welcome to FLOREX!' : 'You are signed in.');

    final router = GoRouter.of(context);
    final next = isSignUp && needsApproval ? Routes.approval : widget.returnTo;
    if (next != null) {
      router.replaceWith(next);
    } else if (router.canPop() && router.locationBelow != Routes.welcome) {
      router.pop();
    } else {
      router.go(Routes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(otpViewModelProvider(widget.mode));

    ref.listen(otpViewModelProvider(widget.mode), (previous, next) {
      if (next.step == OtpStep.done && previous?.step != OtpStep.done) _leave(isSignUp: next.isSignUp);
    });

    return Scaffold(
      appBar: FlorexTitleBar(title: state.isSignUp ? 'Create account' : 'Sign in'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppDimens.gutter, 18, AppDimens.gutter, AppDimens.gapXl),
        children: [
          _heading(state),
          if (state.step == OtpStep.enterDetails)
            SignInDetailsStep(
              formKey: _detailsForm,
              state: state,
              phone: _phone,
              name: _name,
              email: _email,
              business: _business,
              onSubmit: _submitDetails,
              onSwitchMode: _switchMode,
              onHelp: () => context.push(Routes.signInHelp),
            )
          else
            SignInCodeStep(
              formKey: _codeForm,
              state: state,
              code: _code,
              onVerify: _verify,
              onResend: _resend,
              onEditDetails: _editDetails,
            ),
        ],
      ),
    );
  }

  Widget _heading(OtpState state) {
    if (state.step != OtpStep.enterDetails) {
      return PageHeading(
        kicker: 'Almost there',
        title: 'Check your WhatsApp',
        intro: 'We sent a ${state.codeLength}-digit code to ${MobileNumber.display(state.phone ?? '')} on WhatsApp. '
            'It is valid for ${state.expiresIn.inMinutes} minutes.',
      );
    }
    return PageHeading(
      kicker: state.isSignUp ? 'Join FLOREX' : 'Your flower exchange',
      title: state.isSignUp ? 'Create your account' : 'Welcome back',
      intro: switch (state) {
        OtpState(isNewNumber: true) =>
          'There is no FLOREX account for this number yet. Fill in your details to create one.',
        OtpState(isSignUp: true) =>
          'Tell us about yourself. We will send a one-time code to your mobile number on WhatsApp.',
        _ => 'Sign in with your mobile number. We will send you a one-time code on WhatsApp.',
      },
    );
  }
}
