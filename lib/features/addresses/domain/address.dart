import 'package:flutter/foundation.dart';

import '../../../core/json/json_reader.dart';
import '../../../core/types/address_format.dart';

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
    this.city,
    this.landmark,
    this.district,
    this.state,
  });

  factory Address.fromJson(Map<String, dynamic> json) => Address(
        id: json.integer('id'),
        label: json.strOrNull('label'),
        recipientName: json.str('recipient_name'),
        recipientPhone: json.str('recipient_phone'),
        pincode: json.str('pincode'),
        area: json.str('area'),
        city: json.strOrNull('city'),
        landmark: json.strOrNull('landmark'),
        district: json.strOrNull('district'),
        state: json.strOrNull('state'),
        fullAddress: json.str('full_address'),
        isDefault: json.flag('is_default'),
      );

  final int id;
  final String? label;
  final String recipientName;
  final String recipientPhone;
  final String pincode;
  final String area;
  final String? city;
  final String? landmark;

  /// Null on an address saved before the standard format.
  final String? district;
  final String? state;
  final String fullAddress;
  final bool isDefault;

  /// The address in the standard order, a line per part.
  List<String> get lines => addressLines(
        fullAddress: fullAddress,
        area: area,
        city: city,
        landmark: landmark,
        district: district,
        state: state,
        pincode: pincode,
      );
}

/// What the customer typed for a new or edited address.
@immutable
class AddressInput {
  const AddressInput({
    required this.recipientName,
    required this.recipientPhone,
    required this.fullAddress,
    required this.area,
    required this.city,
    required this.landmark,
    required this.district,
    required this.state,
    required this.pincode,
    this.label,
    this.isDefault = false,
  });

  final String? label;
  final String recipientName;
  final String recipientPhone;
  final String fullAddress;
  final String area;
  final String city;

  /// Sent even when blank, so clearing it on an edit clears it on the server.
  final String landmark;
  final String district;
  final String state;
  final String pincode;
  final bool isDefault;

  Map<String, dynamic> toJson() => {
        if (label != null) 'label': label!.trim(),
        'recipient_name': recipientName.trim(),
        'recipient_phone': recipientPhone.trim(),
        'full_address': fullAddress.trim(),
        'area': area.trim(),
        'city': city.trim(),
        'landmark': landmark.trim(),
        'district': district.trim(),
        'state': state.trim(),
        'pincode': pincode.trim(),
        'is_default': isDefault,
      };
}
