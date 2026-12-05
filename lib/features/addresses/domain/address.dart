import 'package:flutter/foundation.dart';

import '../../../core/json/json_reader.dart';

@immutable
class Address {
  const Address({
    required this.id,
    required this.recipientName,
    required this.recipientPhone,
    required this.pincode,
    required this.area,
    required this.fullAddress,
    required this.isDefault,
    this.label,
    this.landmark,
  });

  factory Address.fromJson(Map<String, dynamic> json) => Address(
        id: json.integer('id'),
        label: json.strOrNull('label'),
        recipientName: json.str('recipient_name'),
        recipientPhone: json.str('recipient_phone'),
        pincode: json.str('pincode'),
        area: json.str('area'),
        landmark: json.strOrNull('landmark'),
        fullAddress: json.str('full_address'),
        isDefault: json.flag('is_default'),
      );

  final int id;
  final String? label;
  final String recipientName;
  final String recipientPhone;
  final String pincode;
  final String area;
  final String? landmark;
  final String fullAddress;
  final bool isDefault;
}

/// What the customer typed for a new or edited address.
@immutable
class AddressInput {
  const AddressInput({
    required this.recipientName,
    required this.recipientPhone,
    required this.pincode,
    required this.area,
    required this.fullAddress,
    this.label,
    this.landmark,
    this.isDefault = false,
  });

  final String? label;
  final String recipientName;
  final String recipientPhone;
  final String pincode;
  final String area;
  final String? landmark;
  final String fullAddress;
  final bool isDefault;

  Map<String, dynamic> toJson() => {
        if (label != null) 'label': label!.trim(),
        'recipient_name': recipientName.trim(),
        'recipient_phone': recipientPhone.trim(),
        'pincode': pincode.trim(),
        'area': area.trim(),
        if (landmark != null) 'landmark': landmark!.trim(),
        'full_address': fullAddress.trim(),
        'is_default': isDefault,
      };
}
