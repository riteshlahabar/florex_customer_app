import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/core_providers.dart';
import '../domain/intro_slide.dart';
import 'app_providers.dart';

/// The introductory screens to show before the app: none once they were seen.
///
/// Their words come from the server, so a first start waits a moment for them.
/// Without a connection the app opens straight away and asks again next time.
class IntroViewModel extends AsyncNotifier<List<IntroSlide>> {
  static const _patience = Duration(seconds: 4);

  @override
  Future<List<IntroSlide>> build() async {
    final store = ref.watch(introStoreProvider);
    if (await store.isSeen()) return const [];

    final List<IntroSlide> slides;
    try {
      // Read, not watched: settings that arrive later must not put the
      // introduction over an app already in use.
      final bootstrap = await ref.read(bootstrapProvider.future).timeout(_patience);
      slides = IntroSlide.fromSettings(bootstrap.settings);
    } on Object {
      return const [];
    }
    // Switched off by the admin: this device has had its first start.
    if (slides.isEmpty) await store.markSeen();
    return slides;
  }

  /// "Skip" and "Get started".
  Future<void> finish() async {
    state = const AsyncData([]);
    await ref.read(introStoreProvider).markSeen();
  }
}

final introViewModelProvider = AsyncNotifierProvider<IntroViewModel, List<IntroSlide>>(
  IntroViewModel.new,
  retry: (_, _) => null,
);
