import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/failure.dart';
import '../../../core/presentation/mutation.dart';
import 'auth_providers.dart';
import 'session_view_model.dart';

/// Edits the customer's name and email. The phone number is the identity
/// and cannot be changed here.
class ProfileViewModel extends Notifier<bool> {
  /// State: true while saving.
  @override
  bool build() => false;

  Future<Failure?> save({required String name, String? email}) async {
    state = true;
    final failure = await runMutation(() async {
      final user = await ref.read(profileRepositoryProvider).update(name: name, email: email);
      ref.read(sessionViewModelProvider.notifier).updateUser(user);
    });
    state = false;
    return failure;
  }
}

final profileViewModelProvider = NotifierProvider.autoDispose<ProfileViewModel, bool>(ProfileViewModel.new);
