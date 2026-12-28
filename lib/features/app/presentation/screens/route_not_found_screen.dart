import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../router/app_routes.dart';

/// Shown for a location the app has no page for.
class RouteNotFoundScreen extends StatelessWidget {
  const RouteNotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.local_florist_outlined, size: 34),
            const SizedBox(height: 12),
            const Text('That page could not be found.'),
            const SizedBox(height: 18),
            FilledButton(onPressed: () => context.go(Routes.home), child: const Text('GO HOME')),
          ],
        ),
      ),
    ),
  );
}
