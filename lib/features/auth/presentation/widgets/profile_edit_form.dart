import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/presentation/widgets/florex_field.dart';
import '../../../../core/presentation/widgets/florex_form.dart';
import '../../../../core/presentation/widgets/notice_strip.dart';
import '../../../../core/presentation/widgets/panels.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Editing the profile: name and mobile number.
///
/// The email address is shown but not editable - it is the account identity,
/// and moving an account to another inbox needs a code sent to that inbox,
/// which a form cannot do.
class ProfileEditForm extends StatelessWidget {
  const ProfileEditForm({
    required this.formKey,
    required this.name,
    required this.phone,
    required this.email,
    required this.failure,
    required this.isSaving,
    required this.nameError,
    required this.phoneError,
    required this.onSave,
    required this.onCancel,
    super.key,
  });

  final GlobalKey<FlorexFormState> formKey;
  final TextEditingController name;
  final TextEditingController phone;
  final String email;

  /// The whole-form failure; a [ValidationFailure] is shown on its fields
  /// instead, through [nameError] and [phoneError].
  final Failure? failure;

  final bool isSaving;
  final String? nameError;
  final String? phoneError;
  final VoidCallback onSave;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) => FlorexCard(
    padding: const EdgeInsets.all(15),
    child: FlorexForm(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (NoticeStrip.forFailure(failure is ValidationFailure ? null : failure) case final Widget notice) notice,
          FlorexField(
            label: 'Full name',
            controller: name,
            isRequired: true,
            hint: 'Enter your full name',
            serverError: nameError,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.name],
            validator: (value) => value.length < 2 ? 'Please enter your full name.' : null,
          ),
          FlorexField(
            label: 'Mobile number',
            controller: phone,
            hint: '10-digit mobile number',
            keyboardType: TextInputType.phone,
            maxLength: 10,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            serverError: phoneError,
            helper: 'Used only to reach you about a delivery.',
            validator: (value) => value.isEmpty || RegExp(r'^[6-9]\d{9}$').hasMatch(value)
                ? null
                : 'Please enter a valid 10-digit Indian mobile number.',
          ),
          _ReadOnlyEmail(email: email),
          const SizedBox(height: AppDimens.gapMd),
          Row(
            children: [
              Expanded(
                child: PrimaryButton(label: 'Save changes', height: 45, isBusy: isSaving, onPressed: onSave),
              ),
              const SizedBox(width: 9),
              SizedBox(
                width: 110,
                child: SecondaryButton(label: 'Cancel', height: 45, onPressed: onCancel),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _ReadOnlyEmail extends StatelessWidget {
  const _ReadOnlyEmail({required this.email});

  final String email;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 17),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('EMAIL ADDRESS', style: AppText.label),
        const SizedBox(height: AppDimens.gapSm),
        Container(
          height: AppDimens.fieldHeight,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            color: AppColors.blushTint,
            border: Border.all(color: AppColors.line),
            borderRadius: AppDimens.cardRadius,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  email,
                  style: AppText.input.copyWith(color: AppColors.muted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Icon(Icons.lock_outline, size: 13, color: AppColors.muted),
            ],
          ),
        ),
      ],
    ),
  );
}
