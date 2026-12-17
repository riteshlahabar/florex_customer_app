import 'package:flutter/foundation.dart';

import '../../../core/json/json_reader.dart';

/// The server's answer to "email me a code": how long until another one may be
/// asked for, how long this one lives, and how many digits it has.
///
/// The length is read rather than assumed because it is an admin setting
/// (4-8 digits) and the server's own validation follows it - a hardcoded six
/// would start rejecting every code the day the owner changes it.
@immutable
class OtpChallenge {
  const OtpChallenge({required this.resendIn, required this.expiresIn, required this.codeLength});

  factory OtpChallenge.fromJson(Map<String, dynamic> json) => OtpChallenge(
    resendIn: Duration(seconds: json.intOrNull('resend_in') ?? 60),
    expiresIn: Duration(minutes: json.intOrNull('expires_in_minutes') ?? 10),
    codeLength: json.intOrNull('code_length') ?? 6,
  );

  final Duration resendIn;
  final Duration expiresIn;
  final int codeLength;
}
