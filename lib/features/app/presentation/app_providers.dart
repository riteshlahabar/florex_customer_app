import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/core_providers.dart';
import '../data/app_repository_impl.dart';
import '../domain/app_bootstrap.dart';
import '../domain/app_repository.dart';
import '../domain/version_gate.dart';

final appRepositoryProvider = Provider<AppRepository>(
  (ref) => AppRepositoryImpl(ref.watch(apiClientProvider)),
);

/// Settings, header menu, categories and version policy - fetched once per cold start.
final bootstrapProvider = FutureProvider<AppBootstrap>(
  (ref) => ref.watch(appRepositoryProvider).bootstrap(),
);

/// Whether this build must or may update. The splash screen reads this.
final versionStatusProvider = FutureProvider<VersionStatus>((ref) async {
  final config = ref.watch(appConfigProvider);
  final bootstrap = await ref.watch(bootstrapProvider.future);
  return const VersionGate().evaluate(
    current: config.appVersion,
    policy: bootstrap.versions[config.platform],
  );
});
