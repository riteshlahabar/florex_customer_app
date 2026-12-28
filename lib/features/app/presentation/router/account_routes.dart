import 'package:go_router/go_router.dart';

import '../../../addresses/presentation/screens/address_book_screen.dart';
import '../../../addresses/presentation/screens/address_form_screen.dart';
import '../../../auth/presentation/screens/approval_status_screen.dart';
import '../../../auth/presentation/screens/delete_account_screen.dart';
import '../../../auth/presentation/screens/profile_screen.dart';
import '../../../content/presentation/screens/content_page_screen.dart';
import '../../../notifications/presentation/screens/notifications_help_screen.dart';
import '../widgets/nav_scaffold.dart';
import 'app_routes.dart';

/// Profile and the drawer's screens: no tab is theirs, so none is lit.
final accountRoutes = <RouteBase>[
  GoRoute(path: Routes.account, redirect: (_, _) => Routes.profile),
  GoRoute(
    path: Routes.profile,
    name: RouteNames.profile,
    builder: (_, _) => const NavScaffold(tab: null, child: ProfileScreen()),
  ),
  GoRoute(
    path: Routes.approval,
    name: RouteNames.approval,
    builder: (_, _) => const NavScaffold(tab: null, child: ApprovalStatusScreen()),
  ),
  GoRoute(
    path: Routes.deleteAccount,
    name: RouteNames.deleteAccount,
    builder: (_, _) => const NavScaffold(tab: null, child: DeleteAccountScreen()),
  ),
  GoRoute(
    path: Routes.addresses,
    name: RouteNames.addresses,
    builder: (_, _) => const NavScaffold(tab: null, child: AddressBookScreen()),
    routes: [
      GoRoute(
        path: 'new',
        name: RouteNames.addressForm,
        builder: (_, _) => const NavScaffold(tab: null, child: AddressFormScreen()),
      ),
      GoRoute(
        path: ':id',
        builder: (_, state) =>
            NavScaffold(tab: null, child: AddressFormScreen(addressId: int.tryParse(state.pathParameters['id'] ?? ''))),
      ),
    ],
  ),
  GoRoute(
    path: Routes.notifications,
    name: RouteNames.notifications,
    builder: (_, _) => const NavScaffold(tab: null, child: NotificationsHelpScreen()),
  ),
  GoRoute(
    path: Routes.help,
    name: RouteNames.help,
    builder: (_, _) => const NavScaffold(tab: null, child: NotificationsHelpScreen(initialTab: 1)),
  ),
  GoRoute(
    path: '${Routes.page}/:slug',
    name: RouteNames.page,
    builder: (_, state) => NavScaffold(tab: null, child: ContentPageScreen(slug: state.pathParameters['slug']!)),
  ),
];
