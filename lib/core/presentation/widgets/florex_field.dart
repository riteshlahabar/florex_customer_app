import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_dimens.dart';
import '../../theme/app_text_styles.dart';
import 'florex_form.dart';

/// A labelled text field in the FLOREX style.
///
/// Required fields carry a red asterisk, the message a field fails with is
/// shown under that field, and the field registers with the enclosing
/// [FlorexForm] so a failed submit can scroll to and focus it.
///
/// [serverError] is the per-field message from a `ValidationFailure`; it wins
/// over the local validator so the server always has the last word - until the
/// customer edits the field, which clears it.
class FlorexField extends StatefulWidget {
  const FlorexField({
    required this.label,
    required this.controller,
    this.hint,
    this.isRequired = false,
    this.validator,
    this.serverError,
    this.keyboardType,
    this.textInputAction,
    this.obscureText = false,
    this.maxLength,
    this.maxLines = 1,
    this.inputFormatters,
    this.autofillHints,
    this.enabled = true,
    this.helper,
    this.trailingLabel,
    this.onTrailingTap,
    this.onSubmitted,
    this.textAlign = TextAlign.start,
    this.style,
    super.key,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final bool isRequired;
  final String? Function(String value)? validator;
  final String? serverError;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool obscureText;
  final int? maxLength;
  final int maxLines;
  final List<TextInputFormatter>? inputFormatters;
  final Iterable<String>? autofillHints;
  final bool enabled;
  final String? helper;

  /// A link rendered on the label row, e.g. "Forgot password?".
  final String? trailingLabel;
  final VoidCallback? onTrailingTap;

  final ValueChanged<String>? onSubmitted;
  final TextAlign textAlign;
  final TextStyle? style;

  @override
  State<FlorexField> createState() => _FlorexFieldState();
}

class _FlorexFieldState extends State<FlorexField> {
  final _fieldKey = GlobalKey<FormFieldState<String>>();
  final _anchorKey = GlobalKey();
  final _focusNode = FocusNode();

  /// The text the server judged: its message stands only while this is unchanged.
  String? _textAtServerError;

  @override
  void initState() {
    super.initState();
    if (widget.serverError != null) _textAtServerError = widget.controller.text;
  }

  @override
  void didUpdateWidget(FlorexField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.serverError != oldWidget.serverError) {
      _textAtServerError = widget.serverError == null ? null : widget.controller.text;
    }
  }
  FieldRegistry? _registry;
  RegisteredField? _registration;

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
    // The registry is held, not looked up: an inherited widget must not be
    // read during dispose.
    final registration = _registration;
    if (registration != null) _registry?.unregister(registration);
    _focusNode.dispose();
    super.dispose();
  }

  String? _validate(String? value) {
    final serverError = widget.serverError;
    if (serverError != null && (value ?? '') == _textAtServerError) return serverError;

    final text = value?.trim() ?? '';
    if (widget.isRequired && text.isEmpty) return requiredMessageFor(widget.label);
    return widget.validator?.call(text);
  }

  @override
  Widget build(BuildContext context) => Padding(
        // The anchor covers the label too, so revealing the field shows it.
        key: _anchorKey,
        padding: const EdgeInsets.only(bottom: 17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _LabelRow(
              label: widget.label,
              isRequired: widget.isRequired,
              trailingLabel: widget.trailingLabel,
              onTrailingTap: widget.onTrailingTap,
            ),
            const SizedBox(height: AppDimens.gapSm),
            TextFormField(
              key: _fieldKey,
              controller: widget.controller,
              focusNode: _focusNode,
              enabled: widget.enabled,
              obscureText: widget.obscureText,
              keyboardType: widget.keyboardType,
              textInputAction: widget.textInputAction,
              maxLength: widget.maxLength,
              maxLines: widget.obscureText ? 1 : widget.maxLines,
              minLines: widget.maxLines > 1 ? widget.maxLines : null,
              inputFormatters: widget.inputFormatters,
              autofillHints: widget.autofillHints,
              textAlign: widget.textAlign,
              style: widget.style ?? AppText.input,
              cursorColor: AppColors.plum,
              validator: _validate,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              onFieldSubmitted: widget.onSubmitted,
              decoration: InputDecoration(
                hintText: widget.hint,
                helperText: widget.helper,
                counterText: '',
                constraints: BoxConstraints(
                  minHeight: widget.maxLines > 1 ? 0 : AppDimens.fieldHeight,
                ),
              ),
            ),
          ],
        ),
      );
}

/// "Please enter your name." for a field labelled "Name" or "Your name" -
/// never "your your". An acronym keeps its capitals: "PIN code" stays
/// "PIN code", not "pin code".
@visibleForTesting
String requiredMessageFor(String label) {
  final words = label.trim().split(RegExp(r'\s+')).map(
        (word) => _isAcronym(word) ? word : word.toLowerCase(),
      );
  final noun = words.join(' ').replaceFirst(RegExp(r'^your\s+'), '');
  return 'Please enter your $noun.';
}

bool _isAcronym(String word) => word.length > 1 && RegExp(r'^[A-Z0-9]+$').hasMatch(word);

class _LabelRow extends StatelessWidget {
  const _LabelRow({
    required this.label,
    required this.isRequired,
    this.trailingLabel,
    this.onTrailingTap,
  });

  final String label;
  final bool isRequired;
  final String? trailingLabel;
  final VoidCallback? onTrailingTap;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: Text.rich(
              TextSpan(
                text: label,
                style: AppText.label,
                children: [
                  if (isRequired)
                    const TextSpan(
                      text: ' *',
                      style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.w700),
                    ),
                ],
              ),
            ),
          ),
          if (trailingLabel case final String link)
            InkWell(
              onTap: onTrailingTap,
              child: Padding(
                padding: const EdgeInsets.only(left: AppDimens.gapSm),
                child: Text(link, style: AppText.link),
              ),
            ),
        ],
      );
}
