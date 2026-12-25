/// One spelling of an Indian mobile number: its 10 digits, as the server's
/// `MobileNumber` normalises it. `+91 98765 43210` and `098765 43210` are the
/// same account as `9876543210`.
abstract final class MobileNumber {
  static final _valid = RegExp(r'^[6-9]\d{9}$');

  static String normalise(String typed) {
    final digits = typed.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 12 && digits.startsWith('91')) return digits.substring(2);
    if (digits.length == 11 && digits.startsWith('0')) return digits.substring(1);
    return digits;
  }

  static bool isValid(String typed) => _valid.hasMatch(normalise(typed));

  /// `+91 98765 43210`, for the customer to check. Anything else as it is.
  static String display(String phone) =>
      _valid.hasMatch(phone) ? '+91 ${phone.substring(0, 5)} ${phone.substring(5)}' : phone;
}
