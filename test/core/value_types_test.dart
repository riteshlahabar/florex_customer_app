import 'package:customer_florex_app/core/config/app_config.dart';
import 'package:customer_florex_app/core/types/app_version.dart';
import 'package:customer_florex_app/core/types/server_date.dart';
import 'package:customer_florex_app/features/app/domain/app_bootstrap.dart';
import 'package:customer_florex_app/features/app/domain/version_gate.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('release builds refuse a plain-http API', () {
    expect(() => AppConfig.assertSecureBaseUrl('http://api.florex.in/api/v1', isDebug: false), throwsStateError);
    AppConfig.assertSecureBaseUrl('https://api.florex.in/api/v1', isDebug: false);
    AppConfig.assertSecureBaseUrl('http://10.0.2.2:8000/api/v1', isDebug: true);
  });

  test('versions compare numerically', () {
    expect(AppVersion.parse('1.9.0') < AppVersion.parse('1.10.0'), isTrue);
    expect(AppVersion.parse('2.0.0+7'), AppVersion.parse('2.0'));
  });

  test('the version gate forces, suggests or allows', () {
    const gate = VersionGate();
    const policy = VersionPolicy(minimum: '1.2.0', latest: '1.4.0');

    expect(gate.evaluate(current: '1.1.9', policy: policy), VersionStatus.updateRequired);
    expect(gate.evaluate(current: '1.3.0', policy: policy), VersionStatus.updateAvailable);
    expect(gate.evaluate(current: '1.4.0', policy: policy), VersionStatus.upToDate);
    expect(gate.evaluate(current: '1.0.0', policy: null), VersionStatus.upToDate);
  });

  test('API dates are built from calendar fields as dd-mm-yyyy', () {
    expect(formatApiDate(DateTime(2026, 3, 7)), '07-03-2026');
  });
}
