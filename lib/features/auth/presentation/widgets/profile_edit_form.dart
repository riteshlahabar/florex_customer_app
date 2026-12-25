import 'package:flutter/material.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/presentation/form_save_state.dart';
import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/presentation/widgets/florex_form.dart';
import '../../../../core/presentation/widgets/notice_strip.dart';
import '../../../../core/presentation/widgets/panels.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/types/mobile_number.dart';
import '../../domain/business_details.dart';
import '../../domain/customer_fields.dart';
import '../../domain/user.dart';
import '../business_details_controller.dart';
import 'customer_fields.dart';

/// Editing the profile: name and email and, only while FLOREX asks for more
/// information, the customer type and business details.
///
/// The mobile number is shown but not editable: it is the account identity,
/// and moving an account to another number needs a code sent to that number,
/// which a form cannot do.
class ProfileEditForm extends StatelessWidget {
  const ProfileEditForm({
    required this.formKey,
    required this.user,
    required this.name,
    required this.email,
    required this.business,
    required this.saving,
    required this.onSave,
    super.key,
  });

  final GlobalKey<FlorexFormState> formKey;
  final User user;
  final TextEditingController name;
  final TextEditingController email;
  final BusinessDetailsController business;
  final FormSaveState saving;
  final VoidCallback onSave;

  String? _errorOf(String field) => saving.failure?.messageFor(field);

  /// What no field of this form can show, so it never goes unsaid.
  Failure? get _formFailure {
    final fields = {
      CustomerFields.name,
      CustomerFields.email,
      if (user.canEditBusinessDetails) ...CustomerFields.business,
    };
    return fields.any((field) => _errorOf(field) != null) ? null : saving.failure;
  }

  @override
  Widget build(BuildContext context) => FlorexCard(
        padding: const EdgeInsets.all(15),
        child: FlorexForm(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (NoticeStrip.forFailure(_formFailure) case final Widget notice) notice,
              FullNameField(controller: name, errorOf: _errorOf),
              _ReadOnlyField(
                label: 'Mobile number',
                value: switch (user.phone) {
                  final String phone => MobileNumber.display(phone),
                  null => 'Not added',
                },
              ),
              EmailField(controller: email, errorOf: _errorOf),
              if (user.canEditBusinessDetails)
                BusinessFields(controller: business, errorOf: _errorOf)
              else ...[
                if (user.customerType case final CustomerType type)
                  _ReadOnlyField(label: 'Customer type', value: type.label),
                if (user.businessName case final String businessName)
                  _ReadOnlyField(label: 'Business name', value: businessName),
                if (user.gstin case final String gstin) _ReadOnlyField(label: 'GSTIN', value: gstin),
              ],
              const SizedBox(height: AppDimens.gapMd),
              PrimaryButton(
                label: 'Update profile',
                icon: Icons.check,
                isBusy: saving.isSaving,
                onPressed: saving.isSaving ? null : onSave,
              ),
            ],
          ),
        ),
      );
}

class _ReadOnlyField extends StatelessWidget {
  const _ReadOnlyField({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppText.label),
            const SizedBox(height: AppDimens.gapSm),
            Container(
              constraints: const BoxConstraints(minHeight: AppDimens.fieldHeight),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: AppDimens.gapSm),
              decoration: BoxDecoration(
                color: AppColors.blushTint,
                border: Border.all(color: AppColors.line),
                borderRadius: AppDimens.cardRadius,
              ),
              child: Row(
                children: [
                  Expanded(child: Text(value, style: AppText.input.copyWith(color: AppColors.muted))),
                  const Icon(Icons.lock_outline, size: 13, color: AppColors.muted),
                ],
              ),
            ),
          ],
        ),
      );
}
