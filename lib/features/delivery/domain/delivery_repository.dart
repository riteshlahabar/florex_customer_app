import 'delivery_models.dart';

/// Business rules 1, 2 and 4: where, which day and which slot.
abstract interface class DeliveryRepository {
  Future<Serviceability> checkPincode(String pincode);
  Future<List<DeliveryDate>> dates();

  /// [date] is `dd-mm-yyyy`, as [DeliveryDate.display].
  Future<List<DeliverySlot>> slots(String date);
}
