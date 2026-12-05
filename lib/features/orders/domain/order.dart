import 'package:flutter/foundation.dart';

import '../../../core/json/json_reader.dart';
import '../../../core/types/money.dart';
import '../../../core/types/server_date.dart';
import 'order_parts.dart';

/// An order in a list. Show [statusLabel] as given: the label for
/// `awaiting_confirmation` never reads as confirmed (business rule 5).
@immutable
class OrderSummary {
  const OrderSummary({
    required this.orderNumber,
    required this.status,
    required this.statusLabel,
    required this.total,
    required this.itemCount,
    this.deliveryDate,
    this.placedOn,
  });

  factory OrderSummary.fromJson(Map<String, dynamic> json) => OrderSummary(
        orderNumber: json.str('order_number'),
        status: json.str('status'),
        statusLabel: json.str('status_label'),
        total: Money.fromJson(json.obj('total')),
        itemCount: json.intOrNull('item_count') ?? 0,
        deliveryDate: ServerDate.maybe(json['delivery_date'], json['delivery_date_iso']),
        placedOn: ServerDate.maybe(json['placed_on'], json['placed_on_iso']),
      );

  final String orderNumber;
  final String status;
  final String statusLabel;
  final Money total;
  final int itemCount;
  final ServerDate? deliveryDate;
  final ServerDate? placedOn;
}

@immutable
class Order {
  const Order({
    required this.orderNumber,
    required this.status,
    required this.statusLabel,
    required this.paymentStatus,
    required this.isAwaitingConfirmation,
    required this.isCancellable,
    required this.lines,
    required this.totals,
    required this.recipientName,
    required this.fullAddress,
    required this.pincode,
    this.deliveryDate,
    this.slotLabel,
    this.couponCode,
    this.rejectionReason,
    this.placedOn,
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    final delivery = json.objOrNull('delivery') ?? const <String, dynamic>{};
    final recipient = json.objOrNull('recipient') ?? const <String, dynamic>{};
    return Order(
      orderNumber: json.str('order_number'),
      status: json.str('status'),
      statusLabel: json.str('status_label'),
      paymentStatus: json.strOrNull('payment_status') ?? '',
      isAwaitingConfirmation: json.flag('is_awaiting_confirmation'),
      isCancellable: json.flag('is_cancellable'),
      lines: json.list('items', OrderLine.fromJson),
      totals: OrderTotals.fromJson(json.obj('totals')),
      couponCode: json.objOrNull('coupon')?.strOrNull('code'),
      deliveryDate: ServerDate.maybe(delivery['date'], delivery['date_iso']),
      slotLabel: delivery.strOrNull('slot'),
      recipientName: recipient.strOrNull('name') ?? '',
      fullAddress: recipient.strOrNull('full_address') ?? '',
      pincode: recipient.strOrNull('pincode') ?? '',
      rejectionReason: json.strOrNull('rejection_reason'),
      placedOn: ServerDate.maybe(json['placed_on'], json['placed_on_iso']),
    );
  }

  final String orderNumber;
  final String status;
  final String statusLabel;
  final String paymentStatus;
  final bool isAwaitingConfirmation;
  final bool isCancellable;
  final List<OrderLine> lines;
  final OrderTotals totals;
  final String? couponCode;
  final ServerDate? deliveryDate;
  final String? slotLabel;
  final String recipientName;
  final String fullAddress;
  final String pincode;
  final String? rejectionReason;
  final ServerDate? placedOn;
}

@immutable
class TrackingEntry {
  const TrackingEntry({required this.status, required this.statusLabel, this.note, this.at});

  factory TrackingEntry.fromJson(Map<String, dynamic> json) => TrackingEntry(
        status: json.str('status'),
        statusLabel: json.str('status_label'),
        note: json.strOrNull('note'),
        at: ServerDate.maybe(json['at'], json['at_iso']),
      );

  final String status;
  final String statusLabel;
  final String? note;
  final ServerDate? at;
}

@immutable
class OrderTracking {
  const OrderTracking({required this.order, required this.timeline});

  factory OrderTracking.fromJson(Map<String, dynamic> json) => OrderTracking(
        order: Order.fromJson(json.obj('order')),
        timeline: json.list('timeline', TrackingEntry.fromJson),
      );

  final Order order;
  final List<TrackingEntry> timeline;
}
