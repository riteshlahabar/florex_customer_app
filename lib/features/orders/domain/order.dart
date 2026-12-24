import 'package:flutter/foundation.dart';

import '../../../core/json/json_reader.dart';
import '../../../core/types/address_format.dart' as format;
import '../../../core/types/money.dart';
import '../../../core/types/server_date.dart';
import 'order_parts.dart';
import 'order_payment.dart';
import 'payment_request.dart';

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
    required this.payment,
    this.deliveryDate,
    this.placedOn,
    this.slotLabel,
    this.lines = const [],
    this.timeline = const [],
  });

  factory OrderSummary.fromJson(Map<String, dynamic> json) => OrderSummary(
        orderNumber: json.str('order_number'),
        status: json.str('status'),
        statusLabel: json.str('status_label'),
        total: Money.fromJson(json.obj('total')),
        itemCount: json.intOrNull('item_count') ?? 0,
        payment: OrderPayment.fromJson(json),
        deliveryDate: ServerDate.maybe(json['delivery_date'], json['delivery_date_iso']),
        placedOn: ServerDate.maybe(json['placed_on'], json['placed_on_iso']),
        slotLabel: json.strOrNull('delivery_slot_label'),
        lines: json.list('items', OrderLine.fromJson),
        timeline: json.list('timeline', TrackingEntry.fromJson),
      );

  final String orderNumber;
  final String status;
  final String statusLabel;
  final Money total;
  final int itemCount;
  final OrderPayment payment;
  final ServerDate? deliveryDate;
  final ServerDate? placedOn;
  final String? slotLabel;

  /// The flowers and the status history (oldest first), so the "My order"
  /// card needs no per-order tracking call.
  final List<OrderLine> lines;
  final List<TrackingEntry> timeline;
}

@immutable
class Order {
  const Order({
    required this.orderNumber,
    required this.status,
    required this.statusLabel,
    required this.payment,
    required this.isAwaitingConfirmation,
    required this.isAwaitingPayment,
    required this.isCancellable,
    required this.canRequestCancellation,
    required this.isAwaitingCancellation,
    required this.lines,
    required this.totals,
    required this.recipientName,
    required this.addressLines,
    this.deliveryDate,
    this.slotLabel,
    this.couponCode,
    this.rejectionReason,
    this.cancellationClosedReason,
    this.placedOn,
    this.paymentRequest,
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    final delivery = json.objOrNull('delivery') ?? const <String, dynamic>{};
    final recipient = json.objOrNull('recipient') ?? const <String, dynamic>{};
    return Order(
      orderNumber: json.str('order_number'),
      status: json.str('status'),
      statusLabel: json.str('status_label'),
      payment: OrderPayment.fromJson(json),
      isAwaitingConfirmation: json.flag('is_awaiting_confirmation'),
      isAwaitingPayment: json.flag('is_awaiting_payment'),
      // An unpaid online order is not the customer's to cancel: it expires.
      isCancellable: json.flag('is_cancellable') && !json.flag('is_awaiting_payment'),
      canRequestCancellation: json.flag('can_request_cancellation'),
      isAwaitingCancellation: json.strOrNull('cancellation_requested_on') != null,
      lines: json.list('items', OrderLine.fromJson),
      totals: OrderTotals.fromJson(json.obj('totals')),
      couponCode: json.objOrNull('coupon')?.strOrNull('code'),
      deliveryDate: ServerDate.maybe(delivery['date'], delivery['date_iso']),
      slotLabel: delivery.strOrNull('slot'),
      recipientName: recipient.strOrNull('name') ?? '',
      addressLines: format.addressLines(
        fullAddress: recipient.strOrNull('full_address'),
        area: recipient.strOrNull('area'),
        city: recipient.strOrNull('city'),
        landmark: recipient.strOrNull('landmark'),
        district: recipient.strOrNull('district'),
        state: recipient.strOrNull('state'),
        pincode: recipient.strOrNull('pincode'),
      ),
      rejectionReason: json.strOrNull('rejection_reason'),
      cancellationClosedReason: json.strOrNull('cancellation_closed_reason'),
      placedOn: ServerDate.maybe(json['placed_on'], json['placed_on_iso']),
      paymentRequest: PaymentRequest.maybe(json.objOrNull('payment')),
    );
  }

  final String orderNumber;
  final String status;
  final String statusLabel;
  final OrderPayment payment;
  final bool isAwaitingConfirmation;

  /// The server still waits for the customer's payment.
  final bool isAwaitingPayment;

  /// FLOREX has not started: cancelling takes effect straight away.
  final bool isCancellable;

  /// FLOREX has started: the customer can only ask, and an admin decides.
  final bool canRequestCancellation;

  /// Asked already, not answered yet.
  final bool isAwaitingCancellation;
  final List<OrderLine> lines;
  final OrderTotals totals;
  final String? couponCode;
  final ServerDate? deliveryDate;
  final String? slotLabel;
  final String recipientName;

  /// The delivery address as it was when the order was placed.
  final List<String> addressLines;
  final String? rejectionReason;

  /// Why this order can no longer be cancelled, worded by the server (the
  /// cutoff is an admin setting). Null when there is nothing to explain.
  final String? cancellationClosedReason;
  final ServerDate? placedOn;

  /// Only on an order just placed or asked to be paid; null when read back.
  final PaymentRequest? paymentRequest;

  /// Delivered: each line may now be reviewed.
  bool get isDelivered => status == 'delivered';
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
