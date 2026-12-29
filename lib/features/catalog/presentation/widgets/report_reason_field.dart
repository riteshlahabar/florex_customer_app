import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/florex_form.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/content_report.dart';
import '../question_copy.dart';

/// Why something is reported: a required choice, worded by the owner.
///
/// It registers with the enclosing [FlorexForm], so a failed submit scrolls to
/// it like any other field. [serverError] stands until another reason is chosen.
class ReportReasonField extends StatefulWidget {
  const ReportReasonField({required this.controller, required this.copy, this.serverError, super.key});

  final ValueNotifier<ReportReason?> controller;
  final QuestionCopy copy;
  final String? serverError;

  @override
  State<ReportReasonField> createState() => _ReportReasonFieldState();
}

class _ReportReasonFieldState extends State<ReportReasonField> {
  final _fieldKey = GlobalKey<FormFieldState<ReportReason>>();
  final _anchorKey = GlobalKey();
  final _focusNode = FocusNode();
  FieldRegistry? _registry;
  RegisteredField? _registration;

  /// The reason the server judged.
  ReportReason? _reasonAtServerError;

  @override
  void didUpdateWidget(ReportReasonField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.serverError != oldWidget.serverError) _reasonAtServerError = widget.controller.value;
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

  String? _validate(ReportReason? reason) {
    if (reason == null) return 'Please choose a reason.';
    return reason == _reasonAtServerError ? widget.serverError : null;
  }

  @override
  Widget build(BuildContext context) => Padding(
        key: _anchorKey,
        padding: const EdgeInsets.only(bottom: 17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text.rich(
              TextSpan(
                text: widget.copy.reportReasonLabel,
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
            DropdownButtonFormField<ReportReason>(
              key: _fieldKey,
              focusNode: _focusNode,
              initialValue: widget.controller.value,
              onChanged: (reason) => widget.controller.value = reason,
              validator: _validate,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              isExpanded: true,
              style: AppText.input,
              hint: Text(widget.copy.reportReasonPlaceholder),
              items: [
                for (final reason in ReportReason.values)
                  DropdownMenuItem(value: reason, child: Text(widget.copy.reasonLabel(reason))),
              ],
            ),
          ],
        ),
      );
}
