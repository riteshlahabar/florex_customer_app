import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/presentation/widgets/async_view.dart';
import '../../../../core/presentation/widgets/florex_app_bar.dart';
import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/presentation/widgets/florex_form.dart';
import '../../../../core/presentation/widgets/section_heading.dart';
import '../../../../core/presentation/widgets/toast.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../app/presentation/router/navigation.dart';
import '../../domain/user.dart';
import '../business_details_controller.dart';
import '../profile_view_model.dart';
import '../session_view_model.dart';
import '../widgets/approval_status_card.dart';
import '../widgets/profile_edit_form.dart';
import '../widgets/profile_photo_header.dart';

/// "Profile": the photo, then the customer's details, edited right here -
/// name and email, with one Update button. Only the profile: the menu lives in
/// the drawer.
///
/// The mobile number is the sign-in identity and is shown but not editable.
/// The business details are editable only while FLOREX asks for more
/// information. A save updates the session, so the drawer header and every
/// other place showing the name or photo change at once.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _form = GlobalKey<FlorexFormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _business = BusinessDetailsController();

  bool _isPrefilled = false;
  bool _isBusinessPrefilled = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _business.dispose();
    super.dispose();
  }

  void _prefill(User user) {
    if (!_isPrefilled) {
      _isPrefilled = true;
      _name.text = user.name ?? '';
      _email.text = user.email;
    }
    // Each time FLOREX asks, starting from what the account holds then.
    if (user.canEditBusinessDetails && !_isBusinessPrefilled) _business.fill(user);
    _isBusinessPrefilled = user.canEditBusinessDetails;
  }

  Future<void> _save() async {
    ref.read(profileViewModelProvider.notifier).clearFailure();
    if (!_form.currentState!.validateAndReveal()) return;

    final answersFlorex = ref.read(sessionViewModelProvider).value?.canEditBusinessDetails ?? false;
    final failure = await ref
        .read(profileViewModelProvider.notifier)
        .save(name: _name.text, email: _email.text, business: answersFlorex ? _business.value : null);
    if (!mounted) return;

    if (failure == null) {
      FocusScope.of(context).unfocus();
      showToast(context, answersFlorex ? 'Details sent to FLOREX' : 'Profile updated');
    } else {
      // Re-validate so the server's per-field messages land on their fields
      // (once they have been rebuilt with them) and the first is scrolled to.
      await WidgetsBinding.instance.endOfFrame;
      if (mounted) _form.currentState?.validateAndReveal();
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
        const SizedBox(height: AppDimens.gapMd),
        ApprovalStatusCard(status: user.approvalStatus),
        const SizedBox(height: AppDimens.gapXl),
        SectionHeading(title: 'Personal details', style: AppText.h3),
        const SizedBox(height: AppDimens.gapMd),
        ProfileEditForm(
          formKey: _form,
          user: user,
          name: _name,
          email: _email,
          business: _business,
          saving: saving,
          onSave: _save,
        ),
        const SizedBox(height: AppDimens.gapLg),
        Text(
          'Your mobile number is how you sign in, so it cannot be changed here. '
          'Order emails go to your email address.',
          style: AppText.micro,
        ),
        const SizedBox(height: AppDimens.gapLg),
        Center(
          child: LinkButton(
            label: 'Delete my account',
            color: AppColors.danger,
            onPressed: () => context.goTo(Routes.deleteAccount),
          ),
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
