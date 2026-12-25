import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/core_providers.dart';
import '../../../auth/presentation/price_access_providers.dart';
import 'app_routes.dart';

/// Re-runs [GoRouter.redirect] when the customer signs in or out, or is
/// approved or suspended, so a screen they may no longer open is not left on
/// display.
class AccessRefresh extends ChangeNotifier {
  AccessRefresh(Ref ref) {
    // Not at once: a provider can be worked out while a screen is being built,
    // and the router must not be rebuilt then.
    _subscription = ref.listen(priceScopeProvider, (_, _) => scheduleMicrotask(_refresh));
  }

  late final ProviderSubscription<PriceScope?> _subscription;
  bool _isDisposed = false;

  void _refresh() {
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _subscription.close();
    super.dispose();
  }
}

/// Opens the account status when the server refuses any call with
/// `APPROVAL_REQUIRED` - once, however many calls it refused. Checkout is left
/// behind rather than kept underneath, so Back does not lead to it again.
void openStatusWhenRefused(Ref ref, GoRouter router) {
  final subscription = ref.watch(approvalRequiredSignalProvider).stream.listen((_) {
    final location = router.state.matchedLocation;
    if (location == Routes.approval) return;
    location.startsWith('${Routes.checkout}/') ? router.go(Routes.approval) : router.push(Routes.approval);
  });
  ref.onDispose(subscription.cancel);
}
