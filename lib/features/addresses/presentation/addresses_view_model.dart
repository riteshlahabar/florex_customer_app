import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/core_providers.dart';
import '../../../core/error/failure.dart';
import '../../../core/presentation/async_value_x.dart';
import '../../../core/presentation/mutation.dart';
import '../../auth/presentation/session_view_model.dart';
import '../../delivery/domain/delivery_models.dart';
import '../../delivery/presentation/delivery_providers.dart';
import '../data/address_repository_impl.dart';
import '../domain/address.dart';
import '../domain/address_repository.dart';

final addressRepositoryProvider = Provider<AddressRepository>((ref) => AddressRepositoryImpl(ref.watch(apiClientProvider)));

/// The address book. After any write the list is re-read, because setting a
/// default changes other rows too.
class AddressesViewModel extends AsyncNotifier<List<Address>> {
  AddressRepository get _repo => ref.read(addressRepositoryProvider);

  @override
  Future<List<Address>> build() {
    // A new session (sign-out, another account) drops the old address book,
    // and [defaultAddressProvider] with it.
    ref.watch(sessionKeyProvider);
    return ref.watch(addressRepositoryProvider).list();
  }

  Future<Failure?> create(AddressInput input) => _write(() => _repo.create(input));

  Future<Failure?> edit(int id, AddressInput input) => _write(() => _repo.update(id, input));

  Future<Failure?> delete(int id) => _write(() => _repo.delete(id));

  Future<Failure?> makeDefault(int id) => _write(() => _repo.makeDefault(id));

  /// Where [pincode] is, to fill in a blank district and state. Null when it
  /// cannot be looked up: the customer types them instead.
  Future<Serviceability?> placeOf(String pincode) async {
    Serviceability? place;
    final failure = await runMutation(() async {
      place = await ref.read(deliveryRepositoryProvider).checkPincode(pincode);
    });
    return failure == null ? place : null;
  }

  Future<Failure?> _write(Future<void> Function() action) => runMutation(() async {
        await action();
        final fresh = await _repo.list();
        if (ref.mounted) state = AsyncData(fresh);
      });
}

final addressesViewModelProvider = AsyncNotifierProvider<AddressesViewModel, List<Address>>(AddressesViewModel.new);

/// The default address, to prefill checkout.
final defaultAddressProvider = Provider<Address?>((ref) {
  final addresses = ref.watch(addressesViewModelProvider).currentValue ?? const [];
  return addresses.where((a) => a.isDefault).firstOrNull ?? addresses.firstOrNull;
});
