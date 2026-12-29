import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/presentation/widgets/toast.dart';
import '../../../auth/presentation/session_view_model.dart';
import 'app_routes.dart';

/// Opens [location], a form that needs a customer, over the current page. A
/// guest reads [prompt] and signs in first; signing in comes back here and the
/// form opens.
Future<void> openSignedIn(BuildContext context, String location, {required String prompt, Object? extra}) async {
  // Both are taken now: signing in loads the page underneath again, and the
  // button that was tapped is gone by then.
  final router = GoRouter.of(context);
  final container = ProviderScope.containerOf(context, listen: false);

  if (!container.read(isSignedInProvider)) {
    showToast(context, prompt);
    await router.push(Routes.signIn);
    if (!container.read(isSignedInProvider)) return;
  }
  await router.push(location, extra: extra);
}
