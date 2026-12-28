import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/core_providers.dart';
import '../domain/store_link.dart';
import '../domain/version_gate.dart';
import 'app_providers.dart';

/// The app's page in this phone's store; null until the owner has set it.
final storeLinkProvider = Provider<Uri?>((ref) {
  final platform = ref.watch(appConfigProvider).platform;
  return storeLinkOf(ref.watch(bootstrapProvider).value?.versions[platform]?.storeUrl);
});

/// This build is older than the oldest one the API still serves.
final isUpdateRequiredProvider = Provider<bool>(
  (ref) => ref.watch(versionStatusProvider).value == VersionStatus.updateRequired,
);

/// Whether to suggest the newer version, until the customer says "later" - for
/// this run of the app.
class UpdateSuggestion extends Notifier<bool> {
  bool _isDismissed = false;

  @override
  bool build() =>
      ref.watch(versionStatusProvider).value == VersionStatus.updateAvailable &&
      ref.watch(storeLinkProvider) != null &&
      !_isDismissed;

  void dismiss() {
    _isDismissed = true;
    state = false;
  }
}

final updateSuggestionProvider = NotifierProvider<UpdateSuggestion, bool>(UpdateSuggestion.new);
