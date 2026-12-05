import '../../../core/types/app_version.dart';
import 'app_bootstrap.dart';

enum VersionStatus { upToDate, updateAvailable, updateRequired }

/// Decides whether this build must or may update. Pure, so it is unit-tested
/// without any I/O.
class VersionGate {
  const VersionGate();

  VersionStatus evaluate({required String current, required VersionPolicy? policy}) {
    if (policy == null) return VersionStatus.upToDate;
    final installed = AppVersion.parse(current);
    if (installed < AppVersion.parse(policy.minimum)) return VersionStatus.updateRequired;
    if (installed < AppVersion.parse(policy.latest)) return VersionStatus.updateAvailable;
    return VersionStatus.upToDate;
  }
}
