import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/core_providers.dart';
import '../../../core/error/failure.dart';
import '../../../core/presentation/mutation.dart';
import '../../app/presentation/router/app_routes.dart';
import '../../app/presentation/router/store_paths.dart';
import '../../auth/presentation/price_access_providers.dart';
import '../data/content_repository_impl.dart';
import '../domain/content_models.dart';
import '../domain/content_repository.dart';
import '../domain/home_section.dart';

final _contentRepositoryImplProvider = Provider<ContentRepositoryImpl>((ref) => ContentRepositoryImpl(ref.watch(apiClientProvider)));

final contentRepositoryProvider = Provider<ContentRepository>((ref) => ref.watch(_contentRepositoryImplProvider));

final contactRepositoryProvider = Provider<ContactRepository>((ref) => ref.watch(_contentRepositoryImplProvider));

typedef PolicyLink = ({String label, String route});

/// The server-driven home screen. Its product cards carry prices.
final homeSectionsProvider = FutureProvider<List<HomeSection>>((ref) async {
  final content = ref.watch(contentRepositoryProvider);
  await ref.watchPriceScope();
  return content.home();
});

final contentPageProvider =
    FutureProvider.autoDispose.family<ContentPage, String>((ref, slug) => ref.watch(contentRepositoryProvider).page(slug));

final faqsProvider = FutureProvider.autoDispose<List<FaqGroup>>((ref) => ref.watch(contentRepositoryProvider).faqs());

/// The pages admin lists under the website's customer service links - policies,
/// delivery information - as the label and the route of each. Links the app has
/// a screen of its own for (questions, contact) are left out.
final policyLinksProvider = FutureProvider<List<PolicyLink>>((ref) async {
  final links = await ref.watch(contentRepositoryProvider).serviceLinks();
  return [
    for (final link in links)
      if (routeForStorePath(Uri.tryParse(link.url)?.path ?? '') case final route? when route.startsWith('${Routes.page}/'))
        (label: link.label, route: route),
  ];
});

/// The contact form. State: the server's thank-you message once sent.
class ContactViewModel extends Notifier<String?> {
  @override
  String? build() => null;

  Future<Failure?> send(ContactMessage message) => runMutation(() async {
        final thanks = await ref.read(contactRepositoryProvider).send(message);
        if (ref.mounted) state = thanks;
      });
}

final contactViewModelProvider = NotifierProvider.autoDispose<ContactViewModel, String?>(ContactViewModel.new);
