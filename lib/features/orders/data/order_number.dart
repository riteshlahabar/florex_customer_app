import '../../../core/error/failure.dart';

final _orderNumber = RegExp(r'^[A-Z]{2}\d{1,12}$');

/// Order numbers come from deep links and push payloads too, so they are
/// shape-checked before going into a path.
String checkedOrderNumber(String orderNumber) {
  final value = orderNumber.trim().toUpperCase();
  if (!_orderNumber.hasMatch(value)) throw const NotFoundFailure();
  return value;
}
