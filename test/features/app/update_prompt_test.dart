import 'package:customer_florex_app/core/config/app_config.dart';
import 'package:customer_florex_app/core/di/core_providers.dart';
import 'package:customer_florex_app/core/error/failure.dart';
import 'package:customer_florex_app/core/network/api_client.dart';
import 'package:customer_florex_app/features/app/domain/store_link.dart';
import 'package:customer_florex_app/features/app/domain/version_gate.dart';
import 'package:customer_florex_app/features/app/presentation/app_providers.dart';
import 'package:customer_florex_app/features/app/presentation/update_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/fixtures.dart';

class _MockApi extends Mock implements ApiClient {}

const _store = 'https://play.google.com/store/apps/details?id=com.florex.customer';

/// What build 1.2.0 on Android makes of the versions the server sends.
void main() {
  late _MockApi api;
  late ProviderContainer container;

  setUp(() {
    api = _MockApi();
    container = ProviderContainer.test(
      retry: (_, _) => null,
      overrides: [
        apiClientProvider.overrideWithValue(api),
        appConfigProvider.overrideWithValue(
          const AppConfig(apiBaseUrl: 'https://store.test/api/v1', appVersion: '1.2.0', platform: 'android'),
        ),
      ],
    );
  });

  Future<VersionStatus> answer({required String minimum, required String latest, String? storeUrl = _store}) {
    when(() => api.get('/content/bootstrap')).thenAnswer(
      (_) async => ok({
        'versions': {
          'android': {'minimum': minimum, 'latest': latest, 'store_url': storeUrl},
          'ios': {'minimum': '9.0.0', 'latest': '9.0.0', 'store_url': null},
        },
      }),
    );
    container.listen(updateSuggestionProvider, (_, _) {});
    return container.read(versionStatusProvider.future);
  }

  test('a newer version is suggested until "Later"', () async {
    expect(await answer(minimum: '1.0.0', latest: '1.10.0'), VersionStatus.updateAvailable);

    expect(container.read(updateSuggestionProvider), isTrue);
    expect(container.read(storeLinkProvider), Uri.parse(_store));
    expect(container.read(isUpdateRequiredProvider), isFalse);

    container.read(updateSuggestionProvider.notifier).dismiss();
    expect(container.read(updateSuggestionProvider), isFalse);
  });

  test('without a store address there is nothing to suggest', () async {
    await answer(minimum: '1.0.0', latest: '1.10.0', storeUrl: null);

    expect(container.read(updateSuggestionProvider), isFalse);
    expect(container.read(storeLinkProvider), isNull);
  });

  test('a build that is too old must update, and is not just advised to', () async {
    expect(await answer(minimum: '1.3.0', latest: '1.3.0'), VersionStatus.updateRequired);

    expect(container.read(isUpdateRequiredProvider), isTrue);
    expect(container.read(updateSuggestionProvider), isFalse);
  });

  test('an answer that never comes blocks nobody', () async {
    when(() => api.get('/content/bootstrap')).thenThrow(const NetworkFailure());

    container.listen(updateSuggestionProvider, (_, _) {});
    await expectLater(container.read(bootstrapProvider.future), throwsA(isA<NetworkFailure>()));
    await container.pump();
    expect(container.read(isUpdateRequiredProvider), isFalse);
    expect(container.read(updateSuggestionProvider), isFalse);
  });

  test('only an https page of the two stores is opened', () {
    expect(storeLinkOf(' https://apps.apple.com/app/id1 '), Uri.parse('https://apps.apple.com/app/id1'));
    for (final wrong in [
      null,
      '',
      'http://play.google.com/store',
      'https://play.google.com.evil.test/store',
      'https://play.google.com@evil.test/store',
      'market://details?id=com.florex.customer',
    ]) {
      expect(storeLinkOf(wrong), isNull, reason: '$wrong');
    }
  });
}
