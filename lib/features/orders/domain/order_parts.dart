import 'package:flutter/foundation.dart';

import '../../../core/json/json_reader.dart';
import '../../../core/types/money.dart';
import '../../../core/types/sale_unit.dart';
import 'payment_method.dart';

@immutable
class OrderLine {
  const OrderLine({
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
    this.variantName,
    this.productSlug,
    this.isReviewed = false,
    this.unit = SaleUnit.piece,
  });

  factory OrderLine.fromJson(Map<String, dynamic> json) => OrderLine(
        productName: json.str('product_name'),
        productSlug: json.strOrNull('product_slug'),
        isReviewed: json.flag('is_reviewed'),
        variantName: json.strOrNull('variant_name'),
        quantity: json.integer('quantity'),
        unitPrice: Money.fromJson(json.obj('unit_price')),
        lineTotal: Money.fromJson(json.obj('line_total')),
        unit: SaleUnit.from([json, json.objOrNull('variant')]),
      );

  final String productName;

  /// The product's current slug, for "Write a review"; absent when the
  /// product has since been removed (or the server does not send it).
  final String? productSlug;

  /// Whether this customer has already reviewed the product; missing means no.
  final bool isReviewed;
  final String? variantName;
  final int quantity;
  final Money unitPrice;
  final Money lineTotal;

  /// The unit bought; missing means a piece.
  final SaleUnit unit;
}

@immutable
class OrderTotals {
  const OrderTotals({required this.subtotal, required this.discount, required this.deliveryCharge, required this.tax, required this.total});

  /// Reads the totals from either an order (`totals: {...}`) or a quote
  /// (the same keys at the top level).
  factory OrderTotals.fromJson(Map<String, dynamic> json) => OrderTotals(
        subtotal: Money.fromJson(json.obj('subtotal')),
        discount: Money.fromJson(json.obj('discount')),
        deliveryCharge: Money.fromJson(json.obj('delivery_charge')),
        tax: Money.fromJson(json.obj('tax')),
        total: Money.fromJson(json.obj('total')),
      );

  final Money subtotal;
  final Money discount;
  final Money deliveryCharge;
  final Money tax;
  final Money total;
}

/// The server-priced preview checkout shows before placing.
@immutable
class OrderQuote {
  const OrderQuote({
    required this.lines,
    required this.totals,
    required this.expectedTotalPaise,
    required this.paymentMethods,
    required this.isTestMode,
  });

  factory OrderQuote.fromJson(Map<String, dynamic> json) => OrderQuote(
        lines: json.list('items', OrderLine.fromJson),
        totals: OrderTotals.fromJson(json),
        expectedTotalPaise: json.integer('expected_total_paise'),
        paymentMethods: json.list('payment_methods', PaymentMethod.fromJson),
        isTestMode: json.flag('payment_test_mode'),
      );

  final List<OrderLine> lines;
  final OrderTotals totals;

  /// Sent back when placing, so a moved total becomes PRICE_CHANGED instead
  /// of a silent charge.
  final int expectedTotalPaise;

  /// What the server lists, including methods this app does not use.
  final List<PaymentMethod> paymentMethods;

  /// The server confirms orders without taking money; the customer is told so.
  final bool isTestMode;

  /// The one checkout pays with; null means nothing can be ordered right now.
  PaymentMethod? get onlinePayment => paymentMethods.where((m) => m.value == PaymentMethod.razorpay).firstOrNull;
}
