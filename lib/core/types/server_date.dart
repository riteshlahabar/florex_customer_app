import 'package:flutter/foundation.dart';

/// A date or date-time as the API sends it: the IST display string
/// (`dd-mm-yyyy` or `dd-mm-yyyy HH:mm`) plus an ISO value.
///
/// The server has already applied IST. Render [display]; use [iso] for
/// pickers and sorting. No timezone is ever applied on the device.
@immutable
class ServerDate {
  const ServerDate({required this.display, this.iso});

  static ServerDate? maybe(Object? display, [Object? iso]) => display is String
      ? ServerDate(display: display, iso: iso is String ? DateTime.tryParse(iso) : null)
      : null;

  final String display;
  final DateTime? iso;

  @override
  bool operator ==(Object other) => other is ServerDate && other.display == display;

  @override
  int get hashCode => display.hashCode;

  @override
  String toString() => display;
}

/// The `dd-mm-yyyy` format the API takes for a delivery date, built from the
/// calendar fields only - never converted through a timezone.
String formatApiDate(DateTime date) {
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(date.day)}-${two(date.month)}-${date.year}';
}
