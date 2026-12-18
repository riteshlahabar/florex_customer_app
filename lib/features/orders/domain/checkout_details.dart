import 'package:flutter/foundation.dart';

/// What checkout collects. The server re-validates every field (PIN, date,
/// slot capacity) at placement, whatever the app checked earlier.
@immutable
class CheckoutDetails {
  const CheckoutDetails({
    required this.pincode,
    required this.deliveryDate,
    required this.slotId,
    required this.recipientName,
    required this.recipientPhone,
    required this.area,
    required this.fullAddress,
    this.city,
    this.landmark,
    this.district,
    this.state,
    this.specialInstructions,
    this.couponCode,
  });

  final String pincode;

  /// `dd-mm-yyyy`, as `DeliveryDate.display`.
  final String deliveryDate;
  final int slotId;
  final String recipientName;
  final String recipientPhone;
  final String area;
  final String fullAddress;
  final String? city;
  final String? landmark;

  /// Null for an address saved before the standard format; the server then
  /// fills it in from the PIN.
  final String? district;
  final String? state;
  final String? specialInstructions;
  final String? couponCode;

  Map<String, dynamic> quoteJson() => {
        'pincode': pincode.trim(),
        'delivery_date': deliveryDate,
        'delivery_slot_id': slotId,
        if (couponCode != null && couponCode!.trim().isNotEmpty) 'coupon_code': couponCode!.trim(),
      };

  Map<String, dynamic> placeJson(int expectedTotalPaise) => {
        ...quoteJson(),
        'recipient_name': recipientName.trim(),
        'recipient_phone': recipientPhone.trim(),
        'full_address': fullAddress.trim(),
        'area': area.trim(),
        for (final MapEntry(:key, :value) in {
          'city': city?.trim() ?? '',
          'landmark': landmark?.trim() ?? '',
          'district': district?.trim() ?? '',
          'state': state?.trim() ?? '',
        }.entries)
          if (value.isNotEmpty) key: value,
        if (specialInstructions != null && specialInstructions!.trim().isNotEmpty)
          'special_instructions': specialInstructions!.trim(),
        'expected_total_paise': expectedTotalPaise,
      };
}
