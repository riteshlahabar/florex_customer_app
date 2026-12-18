import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/presentation/widgets/async_view.dart';
import '../../../../core/presentation/widgets/florex_app_bar.dart';
import '../../../../core/presentation/widgets/florex_form.dart';
import '../../../../core/presentation/widgets/section_heading.dart';
import '../../../../core/presentation/widgets/toast.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/user.dart';
import '../profile_view_model.dart';
import '../session_view_model.dart';
import '../widgets/profile_edit_form.dart';
import '../widgets/profile_photo_header.dart';

/// "Profile": the photo, then the customer's details, edited right here -
/// name and mobile number, with one Update button. Only the profile: the
/// menu lives in the drawer.
///
/// The email address is the sign-in identity and is shown but not editable.
/// The mobile number is only a delivery contact, so it stays optional. A save
/// updates the session, so the drawer header and every other place showing
/// the name or photo change at once.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _form = GlobalKey<FlorexFormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();

  bool _isPrefilled = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _prefill(User user) {
    if (_isPrefilled) return;
    _isPrefilled = true;
    _name.text = user.name ?? '';
    _phone.text = user.phone ?? '';
  }

  Future<void> _save() async {
    ref.read(profileViewModelProvider.notifier).clearFailure();
    if (!_form.currentState!.validateAndReveal()) return;

    final phone = _phone.text.trim();
    final failure = await ref
        .read(profileViewModelProvider.notifier)
        .save(name: _name.text.trim(), phone: phone.isEmpty ? null : phone);
    if (!mounted) return;

    if (failure == null) {
      FocusScope.of(context).unfocus();
      showToast(context, 'Profile updated');
    } else if (failure is ValidationFailure) {
      // Re-validate so the server's per-field messages land on their fields
      // (once they have been rebuilt with them) and the first is scrolled to.
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      _form.currentState!.validateAndReveal();
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionViewModelProvider);

    return Scaffold(
      appBar: const FlorexTitleBar(title: 'Profile'),
      body: AsyncView<User?>(
        value: session,
        onRetry: () => ref.invalidate(sessionViewModelProvider),
        builder: (context, user) => user == null ? const _NotSignedIn() : _body(user),
      ),
    );
  }

  Widget _body(User user) {
    _prefill(user);
    final saving = ref.watch(profileViewModelProvider);

    return ListView(
      padding: const EdgeInsets.fromLTRB(AppDimens.gutter, AppDimens.gapLg, AppDimens.gutter, AppDimens.gapXl),
      children: [
        ProfilePhotoHeader(user: user),
        const SizedBox(height: AppDimens.gapXl),
        SectionHeading(title: 'Personal details', style: AppText.h3),
        const SizedBox(height: AppDimens.gapMd),
        ProfileEditForm(
          formKey: _form,
          name: _name,
          phone: _phone,
          email: user.email,
          failure: saving.failure,
          isSaving: saving.isSaving,
          nameError: saving.errorFor('name'),
          phoneError: saving.errorFor('phone'),
          onSave: _save,
        ),
        const SizedBox(height: AppDimens.gapLg),
        Text(
          'Your email address is how you sign in, so your sign-in code always '
          'goes there and it cannot be changed here. Your mobile number is used '
          'only to reach you about a delivery.',
          style: AppText.micro,
        ),
      ],
    );
  }
}

class _NotSignedIn extends StatelessWidget {
  const _NotSignedIn();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(AppDimens.gutter),
    child: EmptyBlock(
      icon: Icons.person_outline,
      title: 'Not signed in',
      message: 'Sign in to see and edit your FLOREX profile.',
    ),
  );
}
