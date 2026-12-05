import '../../../core/error/failure.dart';
import '../../../core/network/api_client.dart';
import '../domain/delivery_models.dart';
import '../domain/delivery_repository.dart';

/// The delivery endpoints are three small GETs, so the data source is the
/// [ApiClient] itself; a separate data-source class would add nothing.
class DeliveryRepositoryImpl implements DeliveryRepository {
  DeliveryRepositoryImpl(this._api);

  final ApiClient _api;

  static final _pin = RegExp(r'^[1-9]\d{5}$');

  @override
  Future<Serviceability> checkPincode(String pincode) async {
    final pin = pincode.trim();
    if (!_pin.hasMatch(pin)) {
      throw const ValidationFailure('Enter a valid 6-digit PIN code.', fieldErrors: {
        'pincode': ['Enter a valid 6-digit PIN code.'],
      });
    }
    return Serviceability.fromJson((await _api.get('/delivery/check/$pin')).object);
  }

  @override
  Future<List<DeliveryDate>> dates() async =>
      (await _api.get('/delivery/dates')).objects.map(DeliveryDate.fromJson).toList(growable: false);

  @override
  Future<List<DeliverySlot>> slots(String date) async => (await _api.get('/delivery/slots', query: {'date': date}))
      .objects
      .map(DeliverySlot.fromJson)
      .toList(growable: false);
}
