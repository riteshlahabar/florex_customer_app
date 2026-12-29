import 'package:customer_florex_app/core/types/quantity_rule.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const tens = QuantityRule(min: 10, step: 5, max: 95);

  test('reads the API fields; missing or impossible ones mean 1 to 99', () {
    expect(QuantityRule.fromJson(const {'min_quantity': 10, 'quantity_step': 5, 'max_quantity': 95}), tens);
    expect(QuantityRule.fromJson(null), QuantityRule.any);
    expect(QuantityRule.fromJson(const {}), QuantityRule.any);
    expect(QuantityRule.fromJson(const {'min_quantity': 0, 'quantity_step': 0}), QuantityRule.any);
    expect(QuantityRule.fromJson(const {'min_quantity': 10, 'max_quantity': 4}).max, 10);
  });

  test('allows the minimum, then whole steps up to the largest', () {
    expect([for (var q = 0; q <= 30; q++) if (tens.allows(q)) q], [10, 15, 20, 25, 30]);
    expect(tens.allows(95), isTrue);
    expect(tens.allows(100), isFalse);
  });

  test('steps up and down inside the minimum and the largest', () {
    expect(tens.increase(10), 15);
    expect(tens.decrease(15), 10);
    expect(tens.decrease(10), 10);
    expect(tens.increase(95), 95);
    expect(QuantityRule.any.increase(1), 2);
    expect(QuantityRule.any.decrease(120), 99, reason: 'a line over the largest comes back to it');
  });

  test('a quantity the rule no longer allows lands on one it does', () {
    expect(tens.increase(3), 10);
    expect(tens.decrease(12), 10);
    expect(tens.fit(12), 10);
    expect(tens.fit(20), 20);
    expect(tens.fit(100), 10);
  });

  test('adding again reaches the next allowed quantity', () {
    const sevens = QuantityRule(min: 10, step: 7, max: 94);
    expect(sevens.nextAfter(0), 10);
    expect(sevens.nextAfter(10), 7);
    expect(sevens.nextAfter(12), 5);
    expect(QuantityRule.any.nextAfter(4), 1);
  });

  test('says how it is sold, and nothing when any quantity will do', () {
    expect(tens.describe(), 'Minimum 10, then in steps of 5.');
    expect(const QuantityRule(min: 4).describe(), 'Minimum 4.');
    expect(const QuantityRule(step: 3).describe(), 'Sold in steps of 3: 1, 4, 7...');
    expect(QuantityRule.any.describe(), isNull);
  });
}
