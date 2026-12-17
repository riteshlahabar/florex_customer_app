import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/failure.dart';
import '../../../core/presentation/mutation.dart';
import 'auth_providers.dart';
import 'session_view_model.dart';

/// Edits the customer's name and contact number. The email address is the
/// identity and cannot be changed here - moving an account to another inbox
/// needs a code sent to it, which a profile form cannot do.
class ProfileViewModel extends Notifier<bool> {
  /// State: true while saving.
  @override
  bool build() => false;

  Future<Failure?> save({required String name, String? phone}) async {
    state = true;
    final failure = await runMutation(() async {
      final user = await ref.read(profileRepositoryProvider).update(name: name, phone: phone);
      ref.read(sessionViewModelProvider.notifier).updateUser(user);
    });
    state = false;
    return failure;
  }
}

final profileViewModelProvider = NotifierProvider.autoDispose<ProfileViewModel, bool>(ProfileViewModel.new);
