import 'package:flutter/foundation.dart';

import 'business_details.dart';

/// What a new customer tells FLOREX. Never the mobile number: that comes only
/// from the code that was verified.
@immutable
class SignUpDetails {
  const SignUpDetails({required this.name, required this.email, required this.business});

  final String name;
  final String email;
  final BusinessDetails business;

  Map<String, dynamic> toJson() => {'name': name.trim(), 'email': email.trim(), ...business.toJson()};
}
