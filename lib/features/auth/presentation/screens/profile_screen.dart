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
import '../widgets/profile_details_card.dart';
import '../widgets/profile_edit_form.dart';
import '../widgets/profile_hero.dart';

/// "My Profile": the customer's details, read-only until they choose to edit.
///
/// The email address is the account identity and is shown but not editable.
/// Name and mobile number are editable; the mobile number is only a delivery
/// contact, so it stays optional.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _form = GlobalKey<FlorexFormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();

  bool _isEditing = false;
  bool _isPrefilled = false;
  Failure? _failure;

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

  String? _fieldError(String field) =>
      _failure is ValidationFailure ? (_failure! as ValidationFailure).firstErrorFor(field) : null;

  Future<void> _save() async {
    setState(() => _failure = null);
    if (!_form.currentState!.validateAndReveal()) return;

    final phone = _phone.text.trim();
    final failure = await ref
        .read(profileViewModelProvider.notifier)
        .save(name: _name.text.trim(), phone: phone.isEmpty ? null : phone);
    if (!mounted) return;
    setState(() => _failure = failure);

    if (failure == null) {
      setState(() => _isEditing = false);
      showToast(context, 'Profile updated');
    } else if (failure is ValidationFailure) {
      // Re-validate so the server's per-field messages land on their fields.
      _form.currentState!.validateAndReveal();
    }
  }

  void _cancel(User user) {
    _isPrefilled = false;
    _prefill(user);
    setState(() {
      _isEditing = false;
      _failure = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionViewModelProvider);

    return Scaffold(
      appBar: const FlorexTitleBar(title: 'My Profile'),
      body: AsyncView<User?>(
        value: session,
        onRetry: () => ref.invalidate(sessionViewModelProvider),
        builder: (context, user) => user == null ? const _NotSignedIn() : _body(user),
      ),
    );
  }

  Widget _body(User user) {
    _prefill(user);

    return ListView(
      padding: const EdgeInsets.fromLTRB(AppDimens.gutter, AppDimens.gapLg, AppDimens.gutter, AppDimens.gapXl),
      children: [
        ProfileHero(user: user),
        const SizedBox(height: AppDimens.gapXl),
        SectionHeading(
          title: 'Personal details',
          style: AppText.h3,
          trailingLabel: _isEditing ? null : 'EDIT DETAILS',
          onTrailingTap: _isEditing ? null : () => setState(() => _isEditing = true),
        ),
        const SizedBox(height: AppDimens.gapMd),
        if (_isEditing)
          ProfileEditForm(
            formKey: _form,
            name: _name,
            phone: _phone,
            email: user.email,
            failure: _failure,
            isSaving: ref.watch(profileViewModelProvider),
            nameError: _fieldError('name'),
            phoneError: _fieldError('phone'),
            onSave: _save,
            onCancel: () => _cancel(user),
          )
        else
          ProfileDetailsCard(user: user),
        const SizedBox(height: AppDimens.gapLg),
        Text(
          'Your email address is your FLOREX account, so your sign-in code always '
          'goes there. Your mobile number is used only to reach you about a '
          'delivery.',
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
