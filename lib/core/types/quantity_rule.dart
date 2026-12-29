import 'package:flutter/foundation.dart';

import '../json/json_reader.dart';

/// How many of a variant may be bought: at least [min], then in steps of
/// [step], up to [max]. With a minimum of 10 and a step of 5 that is 10, 15, 20.
///
/// The API sends `min_quantity`, `quantity_step` and `max_quantity` with every
/// variant and cart line; missing means any quantity from 1 to 99. It mirrors the
/// server's `Catalog\Support\QuantityRule`, which is what enforces it.
@immutable
class QuantityRule {
  const QuantityRule({this.min = 1, this.step = 1, this.max = largest});

  /// The most the server takes at once.
  static const largest = 99;

  static const any = QuantityRule();

  static QuantityRule fromJson(Map<String, dynamic>? json) {
    final min = _atLeast(json?.intOrNull('min_quantity'), 1);
    return QuantityRule(
      min: min,
      step: _atLeast(json?.intOrNull('quantity_step'), 1),
      max: _atLeast(json?.intOrNull('max_quantity') ?? largest, min),
    );
  }

  static int _atLeast(int? value, int lowest) => value == null || value < lowest ? lowest : value;

  final int min;
  final int step;
  final int max;

  bool allows(int quantity) => quantity >= min && quantity <= max && (quantity - min) % step == 0;

  /// [quantity] when it may be bought, else the minimum: what a new option
  /// makes of the quantity chosen for the last one.
  int fit(int quantity) => allows(quantity) ? quantity : min;

  /// One step up or down, landing on an allowed quantity.
  int increase(int quantity) => _capped(_roundUp(quantity + step));
  int decrease(int quantity) => _capped(_roundUp(quantity - step));

  /// How many to add to the [inCart] already there to reach the next allowed
  /// quantity: the minimum for an empty cart, one step more after that.
  int nextAfter(int inCart) => _roundUp(inCart + 1) - inCart;

  /// "Minimum 10, then in steps of 5." - null when any quantity will do.
  String? describe() => switch (this) {
        _ when min > 1 && step > 1 => 'Minimum $min, then in steps of $step.',
        _ when min > 1 => 'Minimum $min.',
        _ when step > 1 => 'Sold in steps of $step: 1, ${1 + step}, ${1 + 2 * step}...',
        _ => null,
      };

  int _capped(int quantity) => quantity > max ? max : quantity;

  int _roundUp(int quantity) => quantity <= min ? min : min + ((quantity - min) / step).ceil() * step;

  @override
  bool operator ==(Object other) =>
      other is QuantityRule && other.min == min && other.step == step && other.max == max;

  @override
  int get hashCode => Object.hash(min, step, max);
}
