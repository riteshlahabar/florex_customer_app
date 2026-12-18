import 'package:flutter/foundation.dart' show immutable;

import '../error/failure.dart';

/// A form's save, as its view-model holds it: busy while it travels, and the
/// last failure - a [ValidationFailure] puts each server message on its own
/// field, anything else shows above the form.
@immutable
class FormSaveState {
  const FormSaveState({this.isSaving = false, this.failure});

  final bool isSaving;
  final Failure? failure;

  /// The server's message for [field], when the last save was refused for it.
  String? errorFor(String field) => switch (failure) {
        final ValidationFailure invalid => invalid.firstErrorFor(field),
        _ => null,
      };

  /// A failure that belongs to no single field (network, server).
  Failure? get formFailure => failure is ValidationFailure ? null : failure;
}
