import 'package:customer_florex_app/core/error/failure.dart';
import 'package:customer_florex_app/core/network/api_client.dart';
import 'package:customer_florex_app/core/network/token_refresher.dart';
import 'package:customer_florex_app/core/storage/cart_token_store.dart';
import 'package:customer_florex_app/core/storage/secure_store.dart';
import 'package:customer_florex_app/core/storage/session_store.dart';
import 'package:customer_florex_app/features/auth/domain/sign_in_mode.dart';
import 'package:customer_florex_app/features/auth/data/auth_repository_impl.dart';
import 'package:customer_florex_app/features/cart/data/cart_repository_impl.dart';
import 'package:customer_florex_app/features/content/data/content_repository_impl.dart';
import 'package:customer_florex_app/features/content/domain/home_section.dart';
import 'package:customer_florex_app/features/delivery/data/delivery_repository_impl.dart';
import 'package:customer_florex_app/features/orders/data/order_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../support/fixtures.dart';

class MockApi extends Mock implements ApiClient {}

class MockRefresher extends Mock implements TokenRefresher {}

void main() {
  late MockApi api;
  late InMemorySecureStore store;

  setUp(() {
    api = MockApi();
    store = InMemorySecureStore();
  });

  group('cart', () {
    test('parses the cart and clamps quantities to 1..99', () async {
      when(() => api.post('/cart/items', body: any(named: 'body'))).thenAnswer((_) async => ok(cartJson()));

      final cart = await CartRepositoryImpl(api, SecureCartTokenStore(store)).add(3, quantity: 500);

      expect(cart.totals.total.paise, 49900);
      expect(cart.lines.single.productName, 'Red Roses');
      verify(() => api.post('/cart/items', body: {'variant_id': 3, 'quantity': 99})).called(1);
    });

    test('merging the guest cart clears the token; with no token nothing is sent', () async {
      final tokens = SecureCartTokenStore(store);
      final repo = CartRepositoryImpl(api, tokens);
      when(() => api.post('/cart/merge')).thenAnswer((_) async => ok(cartJson()));

      await repo.mergeGuestCart();
      verifyNever(() => api.post('/cart/merge'));

      await tokens.save('A' * 40);
      await repo.mergeGuestCart();
      verify(() => api.post('/cart/merge')).called(1);
      expect(await tokens.read(), isNull);
    });
  });

  group('auth', () {
    test('asking for a code returns the window the screen counts down', () async {
      final sessions = SecureSessionStore(store);
      when(
        () => api.post('/auth/otp/send', body: any(named: 'body')),
      ).thenAnswer((_) async => ok({'resend_in': 45, 'expires_in_minutes': 7, 'code_length': 5}));

      final challenge = await AuthRepositoryImpl(
        api: api,
        sessions: sessions,
        refresher: MockRefresher(),
      ).requestOtp('  Asha@Example.com  ');

      expect(challenge.resendIn, const Duration(seconds: 45));
      expect(challenge.expiresIn, const Duration(minutes: 7));
      // Read, never assumed: the admin can change the length.
      expect(challenge.codeLength, 5);
      verify(() => api.post('/auth/otp/send', body: {'email': 'Asha@Example.com'})).called(1);
    });

    test('verifying a code stores the session and returns the user', () async {
      final sessions = SecureSessionStore(store);
      when(() => api.post('/auth/otp/verify', body: any(named: 'body'))).thenAnswer(
        (_) async => ok({'token': 'sanctum-token', 'expires_at_iso': '2027-01-01T00:00:00+05:30', 'user': userJson()}),
      );

      final user = await AuthRepositoryImpl(
        api: api,
        sessions: sessions,
        refresher: MockRefresher(),
      ).verifyOtp(email: 'asha@example.com', code: ' 123456 ', mode: SignInMode.signup, name: '  Asha ');

      expect(user.email, 'asha@example.com');
      expect(user.phone, isNull);
      expect((await sessions.read())!.token, 'sanctum-token');
      verify(
        () => api.post(
          '/auth/otp/verify',
          body: {'email': 'asha@example.com', 'code': '123456', 'mode': 'signup', 'name': 'Asha'},
        ),
      ).called(1);
    });

    test('a login sends the mode and never a name', () async {
      final sessions = SecureSessionStore(store);
      when(
        () => api.post('/auth/otp/verify', body: any(named: 'body')),
      ).thenAnswer((_) async => ok({'token': 't', 'expires_at_iso': '2027-01-01T00:00:00+05:30', 'user': userJson()}));

      await AuthRepositoryImpl(
        api: api,
        sessions: sessions,
        refresher: MockRefresher(),
      ).verifyOtp(email: 'asha@example.com', code: '123456', mode: SignInMode.login, name: 'Asha');

      verify(
        () => api.post('/auth/otp/verify', body: {'email': 'asha@example.com', 'code': '123456', 'mode': 'login'}),
      ).called(1);
    });

    test('a profile edit sends the name and phone, never the email identity', () async {
      final sessions = SecureSessionStore(store);
      when(() => api.patch('/me', body: any(named: 'body'))).thenAnswer((_) async => ok(userJson()));

      await AuthRepositoryImpl(
        api: api,
        sessions: sessions,
        refresher: MockRefresher(),
      ).update(name: ' Asha K ', phone: ' 9822001100 ');

      verify(() => api.patch('/me', body: {'name': 'Asha K', 'phone': '9822001100'})).called(1);
    });

    test('sign-out clears the local session even when the server call fails', () async {
      final sessions = SecureSessionStore(store);
      await sessions.save(const StoredSession(token: 't'));
      when(() => api.post('/auth/logout', body: any(named: 'body'))).thenThrow(const NetworkFailure());

      final repo = AuthRepositoryImpl(api: api, sessions: sessions, refresher: MockRefresher());

      await expectLater(repo.signOut(), throwsA(isA<NetworkFailure>()));
      expect(await sessions.read(), isNull);
    });

    test('refreshes only when the token expires inside the window', () async {
      final sessions = SecureSessionStore(store);
      final refresher = MockRefresher();
      when(refresher.refresh).thenAnswer((_) async => true);
      final now = DateTime.utc(2026, 12, 5);
      final repo = AuthRepositoryImpl(api: api, sessions: sessions, refresher: refresher, clock: () => now);

      await sessions.save(StoredSession(token: 't', expiresAt: now.add(const Duration(days: 20))));
      await repo.refreshIfExpiringSoon();
      verifyNever(refresher.refresh);

      await sessions.save(StoredSession(token: 't', expiresAt: now.add(const Duration(days: 1))));
      await repo.refreshIfExpiringSoon();
      verify(refresher.refresh).called(1);
    });
  });

  test('home drops section types this app version does not know', () async {
    when(() => api.get('/content/home')).thenAnswer(
      (_) async => ok([
        {
          'id': 1,
          'type': 'rich_text',
          'title': 'Hello',
          'config': {'html': '<p>x</p>'},
        },
        {'id': 2, 'type': 'hologram', 'title': 'Future'},
      ]),
    );

    final sections = await ContentRepositoryImpl(api).home();

    expect(sections, hasLength(1));
    expect(sections.single, isA<ConfigSection>());
  });

  test('a malformed order number never reaches the server', () async {
    final repo = OrderRepositoryImpl(api);

    await expectLater(repo.detail('../admin'), throwsA(isA<NotFoundFailure>()));
    verifyZeroInteractions(api);
  });

  test('an invalid PIN code fails locally with a field error', () async {
    await expectLater(DeliveryRepositoryImpl(api).checkPincode('12ab'), throwsA(isA<ValidationFailure>()));
    verifyZeroInteractions(api);
  });
}
