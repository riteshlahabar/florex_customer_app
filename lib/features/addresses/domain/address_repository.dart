import 'address.dart';

abstract interface class AddressRepository {
  Future<List<Address>> list();
  Future<Address> create(AddressInput input);
  Future<Address> update(int id, AddressInput input);
  Future<void> delete(int id);
  Future<Address> makeDefault(int id);
}
