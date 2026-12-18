import 'package:flutter/foundation.dart';

import 'money.dart';

/// What one unit of a variant is: a piece, a bundle, a kg, a dozen...
///
/// The API sends `unit` (a key), `unit_label` (singular) and
/// `unit_label_plural`. Missing means a piece. This is the one place unit
/// text is formatted: "₹500 / bundle", "2 bundles", "3 kg".
@immutable
class SaleUnit {
  const SaleUnit({required this.key, required this.label, required this.plural});

  static const piece = SaleUnit(key: 'piece', label: 'piece', plural: 'pieces');

  /// Labels for the keys the API knows, used when a label is not sent.
  static const known = <String, SaleUnit>{
    'piece': piece,
    'bundle': SaleUnit(key: 'bundle', label: 'bundle', plural: 'bundles'),
    'kg': SaleUnit(key: 'kg', label: 'kg', plural: 'kg'),
    'dozen': SaleUnit(key: 'dozen', label: 'dozen', plural: 'dozens'),
    'pack': SaleUnit(key: 'pack', label: 'pack', plural: 'packs'),
    'bunch': SaleUnit(key: 'bunch', label: 'bunch', plural: 'bunches'),
  };

  /// Reads the unit from the first of [sources] that carries a `unit` or
  /// `unit_label`; none (or only malformed values) gives [piece].
  ///
  /// The server's labels win. Without them a known key gives its own labels;
  /// an unknown key with no labels falls back to [piece].
  static SaleUnit from(Iterable<Map<String, dynamic>?> sources) {
    for (final json in sources) {
      if (json == null) continue;
      final key = _text(json['unit']);
      final label = _text(json['unit_label']);
      if (key == null && label == null) continue;
      final base = known[key];
      if (label == null) return base ?? piece;
      final plural = _text(json['unit_label_plural']) ?? base?.plural ?? label;
      return SaleUnit(key: key ?? label, label: label, plural: plural);
    }
    return piece;
  }

  static SaleUnit fromJson(Map<String, dynamic>? json) => from([json]);

  static String? _text(Object? value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  final String key;

  /// Singular, e.g. "bundle".
  final String label;

  /// Plural, e.g. "bundles"; "kg" stays "kg".
  final String plural;

  /// " / bundle" - what follows a unit price.
  String get perUnit => ' / $label';

  /// "₹500 / bundle".
  String price(Money money) => '${money.display}$perUnit';

  /// "1 piece", "2 bundles", "3 kg".
  String quantity(int count) => '$count ${count == 1 ? label : plural}';

  @override
  bool operator ==(Object other) =>
      other is SaleUnit && other.key == key && other.label == label && other.plural == plural;

  @override
  int get hashCode => Object.hash(key, label, plural);

  @override
  String toString() => key;
}
