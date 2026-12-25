import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../intro_view_model.dart';
import '../screens/intro_screen.dart';
import '../screens/update_required_screen.dart';
import '../update_providers.dart';
import 'splash_view.dart';

/// What stands before the app: a required update, then the introduction of a
/// first start. It sits above the router, so a link the app was opened with is
/// still followed once the customer is through.
class StartGate extends ConsumerWidget {
  const StartGate({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(isUpdateRequiredProvider)) return const UpdateRequiredScreen();

    final intro = ref.watch(introViewModelProvider);
    if (intro.isLoading) return const SplashView();

    final slides = intro.value ?? const [];
    if (slides.isEmpty) return child;
    return IntroScreen(slides: slides, onFinished: ref.read(introViewModelProvider.notifier).finish);
  }
}
