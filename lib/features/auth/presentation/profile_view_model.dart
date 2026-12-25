import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/failure.dart';
import '../../../core/presentation/form_save_state.dart';
import '../../../core/presentation/mutation.dart';
import '../domain/business_details.dart';
import '../domain/customer_fields.dart';
import 'auth_providers.dart';
import 'session_view_model.dart';

/// Edits the customer's name and email and, while FLOREX asks for more
/// information, the business details. The mobile number is the identity and
/// cannot be changed here.
class ProfileViewModel extends Notifier<FormSaveState> {
  @override
  FormSaveState build() {
    ref.watch(sessionKeyProvider);
    return const FormSaveState();
  }

  Future<Failure?> save({required String name, required String email, BusinessDetails? business}) async {
    state = const FormSaveState(isSaving: true);
    final failure = await runMutation(() async {
      final user = await ref.read(profileRepositoryProvider).update(name: name, email: email, business: business);
      ref.read(sessionViewModelProvider.notifier).updateUser(user);
    });

    // FLOREX asked for the details meanwhile: fetch the status, which opens
    // the fields the server is missing.
    if (business == null && CustomerFields.business.any((field) => failure?.messageFor(field) != null)) {
      await ref.read(sessionViewModelProvider.notifier).refreshUser();
    }
    if (ref.mounted) state = FormSaveState(failure: failure);
    return failure;
  }

  /// Drops the server's last messages before the form validates again.
  void clearFailure() {
    if (state.failure != null) state = const FormSaveState();
  }
}

final profileViewModelProvider = NotifierProvider.autoDispose<ProfileViewModel, FormSaveState>(ProfileViewModel.new);
