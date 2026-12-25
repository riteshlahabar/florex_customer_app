import 'package:flutter/foundation.dart';

/// Mirrors `Customers\Enums\CustomerType` on the backend.
enum CustomerType {
  individual('individual', 'Individual'),
  business('business', 'Business');

  const CustomerType(this.apiValue, this.label);

  static CustomerType? maybe(String? value) => values.where((type) => type.apiValue == value).firstOrNull;

  final String apiValue;
  final String label;
}

/// Who the customer buys as. Asked at sign-up, and again only while FLOREX has
/// asked for more information. The checks are the server's (`SignUpFields`).
@immutable
class BusinessDetails {
  const BusinessDetails({required this.type, this.businessName, this.gstin});

  static const maxBusinessNameLength = 150;
  static const gstinLength = 15;

  /// 2-digit state, 10-character PAN, entity digit, Z, check character.
  static final _gstin = RegExp(r'^\d{2}[A-Z]{5}\d{4}[A-Z][1-9A-Z]Z[0-9A-Z]$', caseSensitive: false);

  static bool isGstin(String value) => _gstin.hasMatch(value.trim());

  final CustomerType type;
  final String? businessName;
  final String? gstin;

  /// An individual has no business fields: the server drops them, so they are
  /// not sent.
  Map<String, dynamic> toJson() {
    final name = businessName?.trim() ?? '';
    final number = gstin?.trim().toUpperCase() ?? '';
    return {
      'customer_type': type.apiValue,
      if (type == CustomerType.business) ...{
        'business_name': name,
        if (number.isNotEmpty) 'gstin': number,
      },
    };
  }
}
