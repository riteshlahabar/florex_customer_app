import '../../../core/network/api_client.dart';
import '../domain/address.dart';
import '../domain/address_repository.dart';

class AddressRepositoryImpl implements AddressRepository {
  AddressRepositoryImpl(this._api);

  final ApiClient _api;

  @override
  Future<List<Address>> list() async =>
      (await _api.get('/addresses')).objects.map(Address.fromJson).toList(growable: false);

  @override
  Future<Address> create(AddressInput input) async =>
      Address.fromJson((await _api.post('/addresses', body: input.toJson())).object);

  @override
  Future<Address> update(int id, AddressInput input) async =>
      Address.fromJson((await _api.patch('/addresses/$id', body: input.toJson())).object);

  @override
  Future<void> delete(int id) => _api.delete('/addresses/$id');

  @override
  Future<Address> makeDefault(int id) async => Address.fromJson((await _api.post('/addresses/$id/default')).object);
}
