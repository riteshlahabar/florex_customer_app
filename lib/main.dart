import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/presentation/retry_policy.dart';

/// UI is not built yet - the design is pending. This only proves the app
/// boots with the Riverpod composition root in place.
void main() {
  runApp(const ProviderScope(retry: retryOnlyNetworkFailures, child: FlorexApp()));
}

class FlorexApp extends StatelessWidget {
  const FlorexApp({super.key});

  @override
  Widget build(BuildContext context) => const MaterialApp(
        title: 'FLOREX',
        home: Scaffold(body: Center(child: Text('FLOREX'))),
      );
}
