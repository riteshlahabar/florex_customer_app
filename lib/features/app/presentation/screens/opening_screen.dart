import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../auth/presentation/price_access_providers.dart';
import '../router/navigation.dart';
import '../widgets/splash_view.dart';

/// The splash screen, for as long as the saved session is being read, then
/// [next]. The router sends a page that needs a session here meanwhile.
class OpeningScreen extends ConsumerWidget {
  const OpeningScreen({required this.next, super.key});

  final String next;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isChecking = ref.watch(priceAccessProvider.select((access) => access.isChecking));
    if (!isChecking) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // The router may have moved on by itself already.
        if (context.mounted && (ModalRoute.of(context)?.isCurrent ?? false)) GoRouter.of(context).replaceWith(next);
      });
    }
    return const SplashView();
  }
}
