import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/florex_form.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/business_details.dart';

/// Individual or Business, as a required form field: two options side by side,
/// framed in red with a message when none is chosen or the server refuses it.
class CustomerTypeField extends StatefulWidget {
  const CustomerTypeField({required this.controller, this.serverError, super.key});

  final ValueNotifier<CustomerType?> controller;

  /// Stands until the customer picks the other option.
  final String? serverError;

  @override
  State<CustomerTypeField> createState() => _CustomerTypeFieldState();
}

class _CustomerTypeFieldState extends State<CustomerTypeField> {
  final _fieldKey = GlobalKey<FormFieldState<CustomerType>>();
  final _anchorKey = GlobalKey();
  final _focusNode = FocusNode();
  FieldRegistry? _registry;
  RegisteredField? _registration;

  /// The choice the server judged.
  CustomerType? _typeAtServerError;

  @override
  void initState() {
    super.initState();
    _typeAtServerError = widget.controller.value;
  }

  @override
  void didUpdateWidget(CustomerTypeField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.serverError != oldWidget.serverError) _typeAtServerError = widget.controller.value;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final registry = FlorexFormScope.maybeOf(context);
    if (registry == null || registry == _registry) return;
    _registry = registry;
    _registration = RegisteredField(state: _fieldKey, focusNode: _focusNode, anchor: _anchorKey);
    registry.register(_registration!);
  }

  @override
  void dispose() {
    final registration = _registration;
    if (registration != null) _registry?.unregister(registration);
    _focusNode.dispose();
    super.dispose();
  }

  String? _validate(CustomerType? type) {
    if (widget.serverError case final String error when type == _typeAtServerError) return error;
    return type == null ? 'Choose Individual or Business.' : null;
  }

  @override
  Widget build(BuildContext context) => Padding(
    key: _anchorKey,
    padding: const EdgeInsets.only(bottom: 17),
    child: FormField<CustomerType>(
      key: _fieldKey,
      initialValue: widget.controller.value,
      validator: _validate,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      builder: (field) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              text: 'Customer type',
              style: AppText.label,
              children: const [
                TextSpan(
                  text: ' *',
                  style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDimens.gapSm),
          Focus(
            focusNode: _focusNode,
            child: Row(
              children: [
                for (final type in CustomerType.values) ...[
                  if (type != CustomerType.values.first) const SizedBox(width: AppDimens.gapSm),
                  Expanded(
                    child: _Option(
                      label: type.label,
                      isSelected: field.value == type,
                      hasError: field.hasError,
                      onTap: () {
                        widget.controller.value = type;
                        field.didChange(type);
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (field.errorText case final String message)
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 12),
              child: Text(message, style: AppText.micro.copyWith(color: AppColors.danger)),
            ),
        ],
      ),
    ),
  );
}

class _Option extends StatelessWidget {
  const _Option({required this.label, required this.isSelected, required this.hasError, required this.onTap});

  final String label;
  final bool isSelected;
  final bool hasError;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    inMutuallyExclusiveGroup: true,
    checked: isSelected,
    child: Material(
      color: isSelected ? AppColors.blushTint : AppColors.card,
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: hasError ? AppColors.danger : (isSelected ? AppColors.plum : AppColors.line),
          width: isSelected ? 1.5 : 1,
        ),
        borderRadius: AppDimens.cardRadius,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppDimens.fieldHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Icon(
                  isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                  size: 17,
                  color: isSelected ? AppColors.plum : AppColors.muted,
                ),
                const SizedBox(width: AppDimens.gapSm),
                Expanded(child: Text(label, style: AppText.input)),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
