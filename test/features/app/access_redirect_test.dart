import 'package:customer_florex_app/core/error/failure.dart';
import 'package:customer_florex_app/core/di/core_providers.dart';
import 'package:customer_florex_app/core/network/api_response.dart';
import 'package:customer_florex_app/features/app/presentation/router/app_routes.dart';
import 'package:customer_florex_app/features/app/presentation/router/guarded_routes.dart';
import 'package:customer_florex_app/features/auth/domain/price_access.dart';
import 'package:customer_florex_app/features/auth/domain/user.dart';
import 'package:customer_florex_app/features/auth/presentation/session_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app_harness.dart';
import '../../support/fixtures.dart';
import '../../support/screen_api.dart';

/// Refuses the cart and the quote as the server does once this customer has
/// been suspended, which the app has not heard of yet.
class _SuspendedApi extends ScreenApi {
  bool isSuspended = false;

  void suspend() {
    isSuspended = true;
    me = closedUserJson('suspended');
  }

  void _refuse(String path) {
    if (isSuspended && (path.startsWith('/cart') || path == '/orders/quote')) {
      signal();
      throw const BusinessRuleFailure('APPROVAL_REQUIRED', 'Your account is suspended.');
    }
  }

  /// Stands in for the interceptor, which this fake API replaces.
  late void Function() signal;

  @override
  Future<ApiResponse> get(String path, {Map<String, dynamic>? query}) async {
    _refuse(path);
    return super.get(path, query: query);
  }

  @override
  Future<ApiResponse> post(String path, {Object? body, Map<String, dynamic>? query}) async {
    _refuse(path);
    return super.post(path, body: body, query: query);
  }
}

void main() {
  group('accessRedirect', () {
    PriceAccess customer(String status) => PriceAccess.of(User.fromJson({...userJson(), 'approval_status': status}));
    String? go(String to, PriceAccess access) => accessRedirect(uri: Uri.parse(to), access: access);

    test('a guest goes to sign-in from a page that needs a session, which is remembered', () {
      for (final page in [
        Routes.profile,
        Routes.approval,
        '/orders/FX1',
        '/checkout/payment',
        '/question/red-roses',
        '/report/red-roses/answer/9',
      ]) {
        final target = Uri.parse(go(page, const PriceAccess.guest())!);
        expect(target.path, Routes.signIn);
        expect(returnToOf(target), page);
      }
      for (final page in [Routes.home, Routes.shop, Routes.cart, Routes.wishlist, '/product/red-roses']) {
        expect(go(page, const PriceAccess.guest()), isNull, reason: page);
      }
    });

    test('only an approved customer reaches checkout; the rest stays open', () {
      expect(go('/checkout/address', customer('approved')), isNull);
      for (final status in ['pending', 'info_requested', 'rejected', 'suspended']) {
        expect(go('/checkout/address', customer(status)), Routes.approval);
        expect(go('/orders/FX1', customer(status)), isNull);
        expect(go(Routes.profile, customer(status)), isNull);
      }
    });

    test('a link cannot choose where signing in leads, except to the app\'s own protected pages', () {
      String? returnTo(String from) => returnToOf(Uri(path: Routes.signIn, queryParameters: {'from': from}));

      expect(returnTo('/orders/FX1'), '/orders/FX1');
      for (final other in ['https://evil.test/orders', '//evil.test/orders', '/sign-in', '/ordersx', '']) {
        expect(returnTo(other), isNull, reason: other);
      }
      expect(returnToOf(Uri.parse(Routes.signIn)), isNull);
    });
  });

  testWidgets('a customer not approved cannot open checkout', (tester) async {
    final app = await AppHarness.open(
      tester,
      '/checkout/payment',
      api: ScreenApi()..me = closedUserJson('pending'),
    );

    expect(app.location, Routes.approval);
    expect(find.text('PLACE ORDER'), findsNothing);
  });

  testWidgets('suspended meanwhile: a refused call opens the status once, and Back is not checkout', (tester) async {
    final api = _SuspendedApi();
    final app = await AppHarness.open(tester, Routes.cart, api: api);
    api.signal = app.container.read(approvalRequiredSignalProvider).notify;
    app.router.push('/checkout/address');
    await AppHarness.settle(tester);
    expect(app.location, '/checkout/address');

    api.suspend();
    // Several calls refused together, as a screen makes them.
    api.signal();
    api.signal();
    await AppHarness.settle(tester);

    expect(app.location, Routes.approval);
    expect(find.text('Account suspended'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await AppHarness.settle(tester);
    expect(app.location, isNot(startsWith(Routes.checkout)));
  });

  testWidgets('signing out on a protected page leaves it', (tester) async {
    final app = await AppHarness.open(tester, Routes.profile);
    expect(app.location, Routes.profile);

    await app.container.read(sessionViewModelProvider.notifier).signOut();
    await AppHarness.settle(tester);

    expect(app.location, Routes.signIn);
  });
}
