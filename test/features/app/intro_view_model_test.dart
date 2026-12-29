import 'package:customer_florex_app/core/di/core_providers.dart';
import 'package:customer_florex_app/core/error/failure.dart';
import 'package:customer_florex_app/core/network/api_client.dart';
import 'package:customer_florex_app/core/storage/intro_store.dart';
import 'package:customer_florex_app/core/storage/secure_store.dart';
import 'package:customer_florex_app/features/app/presentation/intro_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/fixtures.dart';

class _MockApi extends Mock implements ApiClient {}

/// The introduction: the admin's words, once per phone, and never in the way.
void main() {
  late _MockApi api;
  late IntroStore store;
  late ProviderContainer container;

  setUp(() {
    api = _MockApi();
    final phone = InMemorySecureStore();
    store = SecureIntroStore(phone);
    container = ProviderContainer.test(
      retry: (_, _) => null,
      overrides: [apiClientProvider.overrideWithValue(api), secureStoreProvider.overrideWithValue(phone)],
    );
  });

  void stubSettings({required String enabled}) => when(() => api.get('/content/bootstrap')).thenAnswer(
        (_) async => ok({
          'settings': {
            'app.intro_enabled': enabled,
            'app.intro_1_title': 'Fresh flowers',
            'app.intro_1_text': 'Every day.',
            'app.intro_1_image': 'https://cdn.test/1.jpg',
            'app.intro_2_title': '  ',
            'app.intro_3_title': 'On your date',
          },
        }),
      );

  test('shows the filled-in screens in order, and not again once finished', () async {
    stubSettings(enabled: '1');

    final slides = await container.read(introViewModelProvider.future);

    expect(slides.map((slide) => slide.title), ['Fresh flowers', 'On your date']);
    expect((slides.first.text, slides.first.imageUrl), ('Every day.', 'https://cdn.test/1.jpg'));
    expect(await store.isSeen(), isFalse);

    await container.read(introViewModelProvider.notifier).finish();
    expect(container.read(introViewModelProvider).value, isEmpty);
    expect(await store.isSeen(), isTrue);

    container.invalidate(introViewModelProvider);
    expect(await container.read(introViewModelProvider.future), isEmpty);
  });

  test('without a connection the app opens, and the introduction waits for the next start', () async {
    when(() => api.get('/content/bootstrap')).thenThrow(const NetworkFailure());

    expect(await container.read(introViewModelProvider.future), isEmpty);
    expect(await store.isSeen(), isFalse);
  });

  test('switched off by the admin: nothing is shown, now or later', () async {
    stubSettings(enabled: '0');

    expect(await container.read(introViewModelProvider.future), isEmpty);
    expect(await store.isSeen(), isTrue);
  });
}
