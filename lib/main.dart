import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/presentation/retry_policy.dart';
import 'core/theme/app_theme.dart';
import 'features/app/presentation/router/app_router.dart';
import 'features/app/presentation/widgets/start_gate.dart';
import 'features/auth/presentation/widgets/session_refresher.dart';

/// The composition root: a Riverpod scope, the FLOREX theme, the router, and
/// before it the required update and the introduction ([StartGate]).
///
/// Nothing else lives here. Objects are built in `core/di/core_providers.dart`
/// and each feature's `*_providers.dart`; screens are reached through
/// `features/app/presentation/router/app_router.dart`.
void main() {
  runApp(const ProviderScope(retry: retryOnlyNetworkFailures, child: FlorexApp()));
}

class FlorexApp extends ConsumerWidget {
  const FlorexApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => SessionRefresher(
        child: MaterialApp.router(
          title: 'FLOREX',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.build(),

          // The design has one light look and no dark variant, so the app pins
          // itself to light rather than half-supporting a dark theme.
          themeMode: ThemeMode.light,
          routerConfig: ref.watch(appRouterProvider),
          builder: (_, child) => StartGate(child: child ?? const SizedBox.shrink()),
        ),
      );
}
