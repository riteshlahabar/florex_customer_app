import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/failure.dart';
import '../../../core/presentation/form_save_state.dart';
import '../../../core/presentation/mutation.dart';
import 'auth_providers.dart';
import 'session_view_model.dart';

/// Edits the customer's name and contact number. The email address is the
/// identity and cannot be changed here - moving an account to another inbox
/// needs a code sent to it, which a profile form cannot do.
class ProfileViewModel extends Notifier<FormSaveState> {
  @override
  FormSaveState build() {
    ref.watch(sessionKeyProvider);
    return const FormSaveState();
  }

  Future<Failure?> save({required String name, String? phone}) async {
    state = const FormSaveState(isSaving: true);
    final failure = await runMutation(() async {
      final user = await ref.read(profileRepositoryProvider).update(name: name, phone: phone);
      ref.read(sessionViewModelProvider.notifier).updateUser(user);
    });
    if (ref.mounted) state = FormSaveState(failure: failure);
    return failure;
  }

  /// Drops the server's last messages before the form validates again.
  void clearFailure() {
    if (state.failure != null) state = const FormSaveState();
  }
}

final profileViewModelProvider = NotifierProvider.autoDispose<ProfileViewModel, FormSaveState>(ProfileViewModel.new);
