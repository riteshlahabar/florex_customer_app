import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/core_providers.dart';
import '../../../core/error/failure.dart';
import '../../../core/presentation/mutation.dart';
import '../data/delivery_repository_impl.dart';
import '../domain/delivery_models.dart';
import '../domain/delivery_repository.dart';

final deliveryRepositoryProvider = Provider<DeliveryRepository>((ref) => DeliveryRepositoryImpl(ref.watch(apiClientProvider)));

/// Bookable dates. Auto-disposed, so a stale list is not reused at checkout.
final deliveryDatesProvider =
    FutureProvider.autoDispose<List<DeliveryDate>>((ref) => ref.watch(deliveryRepositoryProvider).dates());

/// Slots for one `dd-mm-yyyy` date, with live remaining capacity.
final deliverySlotsProvider = FutureProvider.autoDispose.family<List<DeliverySlot>, String>(
  (ref, date) => ref.watch(deliveryRepositoryProvider).slots(date),
);

/// The "do you deliver here?" check on the product page and at checkout.
class PincodeCheckViewModel extends Notifier<Serviceability?> {
  @override
  Serviceability? build() => null;

  Future<Failure?> check(String pincode) => runMutation(() async {
        final result = await ref.read(deliveryRepositoryProvider).checkPincode(pincode);
        if (ref.mounted) state = result;
      });

  void clear() => state = null;
}

final pincodeCheckViewModelProvider =
    NotifierProvider<PincodeCheckViewModel, Serviceability?>(PincodeCheckViewModel.new);
