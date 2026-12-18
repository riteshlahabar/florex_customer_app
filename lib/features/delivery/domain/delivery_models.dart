import 'package:flutter/foundation.dart';

import '../../../core/json/json_reader.dart';
import '../../../core/types/money.dart';

/// Answer to "do you deliver to this PIN?". An unserviceable PIN is a normal
/// answer, not an error.
@immutable
class Serviceability {
  const Serviceability({required this.pincode, required this.isServiceable, required this.deliveryCharge, this.areaName, this.district, this.state});

  factory Serviceability.fromJson(Map<String, dynamic> json) => Serviceability(
        pincode: json.str('pincode'),
        isServiceable: json.flag('is_serviceable'),
        areaName: json.strOrNull('area_name'),
        district: json.strOrNull('district'),
        state: json.strOrNull('state'),
        deliveryCharge: Money.fromJson(json.obj('delivery_charge')),
      );

  final String pincode;
  final bool isServiceable;
  final String? areaName;

  /// Where the PIN is, to fill in an address form. Null when unknown.
  final String? district;
  final String? state;
  final Money deliveryCharge;
}

/// A bookable delivery date. [display] is `dd-mm-yyyy` - also the value the
/// API takes back; [iso] is `yyyy-mm-dd` for a date picker.
@immutable
class DeliveryDate {
  const DeliveryDate({required this.display, required this.iso});

  factory DeliveryDate.fromJson(Map<String, dynamic> json) =>
      DeliveryDate(display: json.str('date'), iso: json.str('iso'));

  final String display;
  final String iso;

  @override
  bool operator ==(Object other) => other is DeliveryDate && other.iso == iso;

  @override
  int get hashCode => iso.hashCode;
}

/// A time slot on a date, with live remaining capacity.
@immutable
class DeliverySlot {
  const DeliverySlot({required this.id, required this.label, required this.date, required this.remaining, required this.isAvailable});

  factory DeliverySlot.fromJson(Map<String, dynamic> json) => DeliverySlot(
        id: json.integer('slot_id'),
        label: json.str('label'),
        date: json.str('date'),
        remaining: json.intOrNull('remaining') ?? 0,
        isAvailable: json.flag('is_available'),
      );

  final int id;
  final String label;
  final String date;
  final int remaining;
  final bool isAvailable;
}
