import 'package:flutter/foundation.dart';

import '../../../core/json/json_reader.dart';
import '../../../core/types/money.dart';
import '../../../core/types/quantity_rule.dart';
import '../../../core/types/sale_unit.dart';

@immutable
class CartLine {
  const CartLine({
    required this.id,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
    required this.isAvailable,
    required this.priceChanged,
    this.variantId,
    this.variantName,
    this.productName,
    this.productSlug,
    this.image,
    this.currentUnitPrice,
    this.isInStock = true,
    this.unit = SaleUnit.piece,
    this.quantityRule = QuantityRule.any,
    this.isQuantityAllowed = true,
    this.stemsPerPack,
  });

  factory CartLine.fromJson(Map<String, dynamic> json) {
    // `variant` and `product` are siblings on a cart item, not nested.
    final variant = json.objOrNull('variant');
    final product = json.objOrNull('product');
    return CartLine(
      id: json.integer('id'),
      quantity: json.integer('quantity'),
      variantId: variant?.intOrNull('id'),
      variantName: variant?.strOrNull('name'),
      productName: product?.strOrNull('name'),
      productSlug: product?.strOrNull('slug'),
      image: product?.strOrNull('image'),
      unitPrice: Money.fromJson(json.obj('unit_price')),
      currentUnitPrice: Money.maybe(json['current_unit_price']),
      priceChanged: json.flag('price_changed'),
      lineTotal: Money.fromJson(json.obj('line_total')),
      isAvailable: json.flag('is_available'),
      // Owner decision: a missing is_in_stock means in stock (an older API does
      // not send it). Keep this default.
      isInStock: json.flagOr('is_in_stock', fallback: true),
      unit: SaleUnit.from([variant, json]),
      quantityRule: QuantityRule.fromJson(variant),
      isQuantityAllowed: json.flagOr('is_quantity_allowed', fallback: true),
      stemsPerPack: variant?.intOrNull('stems_per_pack'),
    );
  }

  final int id;
  final int quantity;
  final int? variantId;
  final String? variantName;
  final String? productName;
  final String? productSlug;
  final String? image;
  final Money unitPrice;
  final Money? currentUnitPrice;
  final bool priceChanged;
  final Money lineTotal;
  final bool isAvailable;
  final bool isInStock;

  /// The variant's unit; missing means a piece.
  final SaleUnit unit;

  final QuantityRule quantityRule;

  /// False when the minimum or the step changed after the line was added: it
  /// needs a new quantity before checkout.
  final bool isQuantityAllowed;

  /// The stems in one unit, when staff filled it in.
  final int? stemsPerPack;
}

/// A preview, not a bill: the server recalculates at placement.
@immutable
class CartTotals {
  const CartTotals({
    required this.subtotal,
    required this.discount,
    required this.deliveryCharge,
    required this.tax,
    required this.total,
    required this.itemCount,
  });

  const CartTotals.zero()
      : subtotal = _zero,
        discount = _zero,
        deliveryCharge = _zero,
        tax = _zero,
        total = _zero,
        itemCount = 0;

  static const _zero = Money(paise: 0, display: '₹0');

  factory CartTotals.fromJson(Map<String, dynamic> json) => CartTotals(
        subtotal: Money.fromJson(json.obj('subtotal')),
        discount: Money.fromJson(json.obj('discount')),
        deliveryCharge: Money.fromJson(json.obj('delivery_charge')),
        tax: Money.fromJson(json.obj('tax')),
        total: Money.fromJson(json.obj('total')),
        itemCount: json.intOrNull('item_count') ?? 0,
      );

  final Money subtotal;
  final Money discount;
  final Money deliveryCharge;
  final Money tax;
  final Money total;
  final int itemCount;
}

@immutable
class Cart {
  const Cart({required this.lines, required this.totals, required this.hasUnavailableItems, this.couponCode, this.couponDescription});

  /// No lines and nothing to pay: whoever may not buy has no cart.
  const Cart.empty()
      : lines = const [],
        totals = const CartTotals.zero(),
        hasUnavailableItems = false,
        couponCode = null,
        couponDescription = null;

  factory Cart.fromJson(Map<String, dynamic> json) {
    final coupon = json.objOrNull('coupon');
    return Cart(
      lines: json.list('items', CartLine.fromJson),
      couponCode: coupon?.strOrNull('code'),
      couponDescription: coupon?.strOrNull('description'),
      totals: CartTotals.fromJson(json.obj('totals')),
      hasUnavailableItems: json.flag('has_unavailable_items'),
    );
  }

  final List<CartLine> lines;
  final String? couponCode;
  final String? couponDescription;
  final CartTotals totals;
  final bool hasUnavailableItems;

  bool get isEmpty => lines.isEmpty;

  /// A line whose variant sold out after it was added.
  bool get hasOutOfStockItems => lines.any((line) => !line.isInStock);

  /// Checkout waits until every line can be delivered, is in stock and has a
  /// quantity it is sold in.
  bool get canCheckout =>
      !hasUnavailableItems && !hasOutOfStockItems && lines.every((line) => line.isQuantityAllowed);
}
