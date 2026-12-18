import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/failure.dart';
import '../../../core/presentation/form_save_state.dart';
import '../domain/address.dart';
import 'addresses_view_model.dart';

/// Saves the add / edit address form through the address book.
class AddressFormViewModel extends Notifier<FormSaveState> {
  @override
  FormSaveState build() => const FormSaveState();

  /// Creates the address when [addressId] is null, otherwise updates it.
  Future<Failure?> save(AddressInput input, {int? addressId}) async {
    state = const FormSaveState(isSaving: true);
    final book = ref.read(addressesViewModelProvider.notifier);
    final failure = addressId == null ? await book.create(input) : await book.edit(addressId, input);
    if (ref.mounted) state = FormSaveState(failure: failure);
    return failure;
  }

  /// Drops the server's last messages before the form validates again.
  void clearFailure() {
    if (state.failure != null) state = const FormSaveState();
  }
}

final addressFormViewModelProvider =
    NotifierProvider.autoDispose<AddressFormViewModel, FormSaveState>(AddressFormViewModel.new);
