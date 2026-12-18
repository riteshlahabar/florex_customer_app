import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/florex_form.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';

/// One to five tappable stars, as a form field.
///
/// The chosen value lives in [controller], the way a text field's lives in its
/// `TextEditingController`. The field registers with the enclosing
/// [FlorexForm], so a failed submit scrolls to it like any other field.
/// [serverError] stands until the customer picks a different rating.
class StarRatingField extends StatefulWidget {
  const StarRatingField({
    required this.label,
    required this.controller,
    this.isRequired = true,
    this.serverError,
    super.key,
  });

  final String label;
  final ValueNotifier<int> controller;
  final bool isRequired;
  final String? serverError;

  @override
  State<StarRatingField> createState() => _StarRatingFieldState();
}

class _StarRatingFieldState extends State<StarRatingField> {
  final _fieldKey = GlobalKey<FormFieldState<int>>();
  final _anchorKey = GlobalKey();
  final _focusNode = FocusNode();
  FieldRegistry? _registry;
  RegisteredField? _registration;

  /// The rating the server judged: its message stands only while this holds.
  int? _valueAtServerError;

  @override
  void initState() {
    super.initState();
    if (widget.serverError != null) _valueAtServerError = widget.controller.value;
  }

  @override
  void didUpdateWidget(StarRatingField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.serverError != oldWidget.serverError) {
      _valueAtServerError = widget.serverError == null ? null : widget.controller.value;
    }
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

  String? _validate(int? value) {
    final rating = value ?? 0;
    if (widget.serverError case final String error when rating == _valueAtServerError) return error;
    if (widget.isRequired && rating < 1) return 'Please choose a rating.';
    return null;
  }

  @override
  Widget build(BuildContext context) => Padding(
        key: _anchorKey,
        padding: const EdgeInsets.only(bottom: 17),
        child: FormField<int>(
          key: _fieldKey,
          initialValue: widget.controller.value,
          validator: _validate,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          builder: (field) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(
                  text: widget.label,
                  style: AppText.label,
                  children: [
                    if (widget.isRequired)
                      const TextSpan(
                        text: ' *',
                        style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.w700),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimens.gapXs),
              Focus(
                focusNode: _focusNode,
                child: Semantics(
                  container: true,
                  label: '${widget.label}, ${field.value ?? 0} of 5 stars',
                  child: Row(
                    children: [
                      for (var star = 1; star <= 5; star++)
                        _Star(
                          number: star,
                          isLit: star <= (field.value ?? 0),
                          isSelected: star == field.value,
                          onTap: () {
                            widget.controller.value = star;
                            field.didChange(star);
                          },
                        ),
                    ],
                  ),
                ),
              ),
              if (field.errorText case final String error)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(error, style: AppText.micro.copyWith(color: AppColors.danger)),
                ),
            ],
          ),
        ),
      );
}

class _Star extends StatelessWidget {
  const _Star({required this.number, required this.isLit, required this.isSelected, required this.onTap});

  final int number;
  final bool isLit;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: isSelected,
        label: number == 1 ? '1 star' : '$number stars',
        excludeSemantics: true,
        child: InkResponse(
          onTap: onTap,
          radius: 24,
          child: SizedBox(
            // 44 logical pixels: a comfortable tap target per star.
            width: 44,
            height: 44,
            child: Icon(
              isLit ? Icons.star : Icons.star_border,
              size: 32,
              color: isLit ? AppColors.amber : AppColors.faint,
            ),
          ),
        ),
      );
}
