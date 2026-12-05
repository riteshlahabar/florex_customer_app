import 'package:flutter/foundation.dart';

/// A money value exactly as the API sends it: integer paise plus the
/// server-formatted display string.
///
/// The app never does currency maths. Render [display]; compare with [paise].
@immutable
class Money {
  const Money({required this.paise, required this.display});

  factory Money.fromJson(Map<String, dynamic> json) => Money(
        paise: (json['paise'] as num).toInt(),
        display: json['display'] as String,
      );

  static Money? maybe(Object? json) =>
      json is Map<String, dynamic> ? Money.fromJson(json) : null;

  final int paise;
  final String display;

  bool get isZero => paise == 0;

  @override
  bool operator ==(Object other) => other is Money && other.paise == paise;

  @override
  int get hashCode => paise.hashCode;

  @override
  String toString() => display;
}
