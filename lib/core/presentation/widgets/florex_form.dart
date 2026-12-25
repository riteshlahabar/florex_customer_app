import 'package:flutter/material.dart';

/// One field's handles, kept so the form can reach it after a failed submit.
@immutable
class RegisteredField {
  const RegisteredField({required this.state, required this.focusNode, this.anchor});

  final GlobalKey<FormFieldState<Object?>> state;
  final FocusNode focusNode;

  /// The whole field, label included: what is scrolled into view. Falls back
  /// to [state] when absent.
  final GlobalKey? anchor;
}

/// Fields register themselves here. "The first invalid field" is the first one
/// down the screen, not the first to register: a field that appears later (a
/// business name, once Business is chosen) may sit above older ones.
class FieldRegistry {
  final List<RegisteredField> _fields = [];

  void register(RegisteredField field) {
    if (!_fields.contains(field)) _fields.add(field);
  }

  void unregister(RegisteredField field) => _fields.remove(field);

  RegisteredField? get firstInvalid {
    final invalid = [
      for (final field in _fields)
        if (field.state.currentState?.hasError ?? false) (field: field, top: _topOf(field)),
    ]..sort((a, b) => a.top.compareTo(b.top));
    return invalid.firstOrNull?.field;
  }

  static double _topOf(RegisteredField field) {
    final box = field.state.currentContext?.findRenderObject();
    return box is RenderBox && box.hasSize ? box.localToGlobal(Offset.zero).dy : double.infinity;
  }
}

/// Lets a [FlorexField] find the form it sits in without being passed a key.
class FlorexFormScope extends InheritedWidget {
  const FlorexFormScope({required this.registry, required super.child, super.key});

  final FieldRegistry registry;

  static FieldRegistry? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FlorexFormScope>()?.registry;

  @override
  bool updateShouldNotify(FlorexFormScope oldWidget) => oldWidget.registry != registry;
}

/// A [Form] that implements the project's submit rule: on failure, scroll to
/// the first invalid field, focus it and leave its message inline.
///
/// ```dart
/// final _form = GlobalKey<FlorexFormState>();
/// ...
/// FlorexForm(key: _form, child: Column(children: [FlorexField(...)]))
/// ...
/// if (_form.currentState!.validateAndReveal()) await submit();
/// ```
class FlorexForm extends StatefulWidget {
  const FlorexForm({required this.child, this.onChanged, super.key});

  final Widget child;
  final VoidCallback? onChanged;

  @override
  State<FlorexForm> createState() => FlorexFormState();
}

class FlorexFormState extends State<FlorexForm> {
  final _formKey = GlobalKey<FormState>();
  final _registry = FieldRegistry();

  /// Validates every field. Returns true when the form may be submitted;
  /// otherwise reveals the first invalid field and returns false.
  bool validateAndReveal() {
    final isValid = _formKey.currentState?.validate() ?? false;
    if (isValid) return true;

    final field = _registry.firstInvalid;
    final context = (field?.anchor ?? field?.state)?.currentContext;
    if (context != null) {
      // The label's top edge sits a little below the top of the viewport, so
      // the label stays visible when the keyboard opens and shrinks the
      // viewport from the bottom. Focus waits for the scroll, or the focused
      // field's own scroll-into-view would fight it and push the label off.
      Scrollable.ensureVisible(
        context,
        alignment: 0.05,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      ).then((_) {
        if (field!.focusNode.context != null) field.focusNode.requestFocus();
      });
    }
    return false;
  }

  /// Clears every field's error so a retry starts clean.
  void reset() => _formKey.currentState?.reset();

  @override
  Widget build(BuildContext context) => FlorexFormScope(
        registry: _registry,
        child: Form(
          key: _formKey,
          onChanged: widget.onChanged,
          child: widget.child,
        ),
      );
}
