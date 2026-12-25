import 'package:go_router/go_router.dart';

import '../../../auth/domain/sign_in_mode.dart';
import '../../../auth/presentation/screens/sign_in_help_screen.dart';
import '../../../auth/presentation/screens/sign_in_screen.dart';
import '../../../auth/presentation/screens/welcome_screen.dart';
import 'app_routes.dart';
import 'guarded_routes.dart';

/// The sign-in flow, kept apart from the rest of the route table.
///
/// These sit outside the tab shell: there is no bottom bar while
/// signing in. Sign-in is a mobile number plus a one-time code sent on
/// WhatsApp, so there is no password screen and no "forgot password" - [SignInHelpScreen] is
/// where a customer who cannot get their code goes.
final authRoutes = <RouteBase>[
  GoRoute(path: Routes.welcome, name: RouteNames.welcome, builder: (_, _) => const WelcomeScreen()),
  GoRoute(
    path: Routes.signIn,
    name: RouteNames.signIn,
    builder: (_, state) => SignInScreen(returnTo: returnToOf(state.uri)),
    routes: [GoRoute(path: 'help', name: RouteNames.signInHelp, builder: (_, _) => const SignInHelpScreen())],
  ),
  GoRoute(
    path: Routes.signUp,
    name: RouteNames.signUp,
    builder: (_, state) => SignInScreen(mode: SignInMode.signup, returnTo: returnToOf(state.uri)),
  ),
];
