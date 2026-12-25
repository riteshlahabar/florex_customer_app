import 'dart:async';

import 'package:customer_florex_app/core/network/api_response.dart';
import 'package:customer_florex_app/core/presentation/async_value_x.dart';
import 'package:customer_florex_app/features/addresses/domain/address.dart';
import 'package:customer_florex_app/features/addresses/domain/address_repository.dart';
import 'package:customer_florex_app/features/addresses/presentation/addresses_view_model.dart';
import 'package:customer_florex_app/features/auth/domain/user.dart';
import 'package:customer_florex_app/features/auth/presentation/session_view_model.dart';
import 'package:customer_florex_app/features/cart/domain/cart.dart';
import 'package:customer_florex_app/features/cart/domain/cart_repository.dart';
import 'package:customer_florex_app/features/cart/presentation/cart_providers.dart';
import 'package:customer_florex_app/features/cart/presentation/cart_view_model.dart';
import 'package:customer_florex_app/features/catalog/domain/product_card.dart';
import 'package:customer_florex_app/features/orders/domain/order_repository.dart';
import 'package:customer_florex_app/features/orders/presentation/checkout_draft.dart';
import 'package:customer_florex_app/features/orders/presentation/current_orders_view_model.dart';
import 'package:customer_florex_app/features/orders/presentation/order_providers.dart';
import 'package:customer_florex_app/features/wishlist/domain/wishlist_repository.dart';
import 'package:customer_florex_app/features/wishlist/presentation/wishlist_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../support/fake_adapter.dart';
import '../support/fixtures.dart';
import '../support/screen_api.dart';

class _MockAddresses extends Mock implements AddressRepository {}

class _MockHistory extends Mock implements OrderHistoryRepository {}

class _MockWishlist extends Mock implements WishlistRepository {}

/// A session that starts as [first] and is switched by the test, as sign-in,
/// sign-out and expiry switch the real one.
class _FakeSession extends SessionViewModel {
  _FakeSession(this.first);

  final User? first;

  @override
  Future<User?> build() async => first;

  void become(User? user) => state = AsyncData(user);
}

class _MockCart extends Mock implements CartRepository {}

class _NoOldCart implements CartMerger {
  @override
  Future<void> mergeGuestCart() async {}
}

User _user(int id) => User.fromJson({...userJson(), 'id': id, 'email': 'user$id@example.com'});

Address _address(int id, String name) =>
    Address.fromJson({...ScreenApi.address, 'id': id, 'recipient_name': name});

const _emptyPage = PageMeta(currentPage: 1, lastPage: 1, total: 0);

/// Customer data follows the session: one customer never sees another's.
void main() {
  late _MockAddresses addresses;
  late User? serverUser; // Whose token the fake server sees.
  final userA = _user(1);
  final userB = _user(2);

  setUp(() {
    addresses = _MockAddresses();
    serverUser = userA;
    when(addresses.list).thenAnswer((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 5));
      return switch (serverUser?.id) {
        1 => [_address(10, 'A home')],
        2 => [_address(20, 'B home')],
        _ => <Address>[],
      };
    });
  });

  ProviderContainer containerFor(List overrides) => ProviderContainer.test(
        retry: (_, _) => null,
        overrides: [
          sessionViewModelProvider.overrideWith(() => _FakeSession(userA)),
          addressRepositoryProvider.overrideWithValue(addresses),
          ...overrides.cast(),
        ],
      );

  test('user B never sees user A\'s addresses after sign-out and sign-in', () async {
    final container = containerFor(const []);
    await container.read(sessionViewModelProvider.future);
    final seenDefaults = <String?>[];
    container.listen(defaultAddressProvider, (_, next) => seenDefaults.add(next?.recipientName), fireImmediately: true);
    final book = container.listen(addressesViewModelProvider, (_, _) {});

    await container.read(addressesViewModelProvider.future);
    expect(container.read(defaultAddressProvider)?.recipientName, 'A home');
    seenDefaults.clear();

    final session = container.read(sessionViewModelProvider.notifier) as _FakeSession;
    serverUser = null;
    session.become(null);
    await container.pump();
    serverUser = userB;
    session.become(userB);
    while (book.read().isLoading) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }

    expect(book.read().value!.map((a) => a.recipientName), ['B home']);
    expect(container.read(defaultAddressProvider)?.recipientName, 'B home');
    expect(seenDefaults, isNot(contains('A home')));
  });

  test('switching straight from A to B shows no leftover of A while B loads', () async {
    final container = containerFor(const []);
    await container.read(sessionViewModelProvider.future);
    final book = container.listen(addressesViewModelProvider, (_, _) {});
    await container.read(addressesViewModelProvider.future);

    serverUser = userB;
    (container.read(sessionViewModelProvider.notifier) as _FakeSession).become(userB);
    await container.pump();

    expect(book.read().isReloading, isTrue);
    expect(book.read().currentValue, isNull, reason: 'A\'s list is only a leftover now');
    expect(container.read(defaultAddressProvider), isNull);

    await container.read(addressesViewModelProvider.future);
    expect(container.read(defaultAddressProvider)?.recipientName, 'B home');
  });

  test('orders and wishlist reload for the new customer', () async {
    final history = _MockHistory();
    final wishlist = _MockWishlist();
    when(() => history.list(perPage: any(named: 'perPage'), scope: any(named: 'scope')))
        .thenAnswer((_) async => const Paged(items: [], meta: _emptyPage));
    when(() => wishlist.list(page: any(named: 'page')))
        .thenAnswer((_) async => const Paged<ProductCard>(items: [], meta: _emptyPage));
    final container = containerFor([
      orderHistoryRepositoryProvider.overrideWithValue(history),
      wishlistRepositoryProvider.overrideWithValue(wishlist),
    ]);
    await container.read(sessionViewModelProvider.future);
    container
      ..listen(currentOrdersViewModelProvider, (_, _) {})
      ..listen(wishlistViewModelProvider, (_, _) {});
    await container.read(currentOrdersViewModelProvider.future);
    await container.read(wishlistViewModelProvider.future);

    (container.read(sessionViewModelProvider.notifier) as _FakeSession).become(userB);
    await container.pump();
    await container.read(currentOrdersViewModelProvider.future);
    await container.read(wishlistViewModelProvider.future);

    verify(() => history.list(perPage: any(named: 'perPage'), scope: any(named: 'scope'))).called(2);
    verify(() => wishlist.list(page: 1)).called(2);
  });

  group('what lands after the customer has gone', () {
    test('a cart change does not put their cart back', () async {
      final cart = _MockCart();
      final late = Completer<Cart>();
      when(() => cart.get(pincode: any(named: 'pincode'))).thenAnswer((_) async => Cart.fromJson(cartJson()));
      when(() => cart.updateQuantity(7, 2)).thenAnswer((_) => late.future);
      final container = containerFor([
        cartRepositoryProvider.overrideWithValue(cart),
        cartMergerProvider.overrideWithValue(_NoOldCart()),
      ]);
      container.listen(cartViewModelProvider, (_, _) {});
      await container.read(cartViewModelProvider.future);
      expect(container.read(cartCountProvider), 1);

      final changing = container.read(cartViewModelProvider.notifier).setQuantity(7, 2);
      (container.read(sessionViewModelProvider.notifier) as _FakeSession).become(null);
      await container.pump();
      late.complete(Cart.fromJson(cartJson(itemCount: 2)));
      await changing;
      await container.pump();

      expect((await container.read(cartViewModelProvider.future)).isEmpty, isTrue);
      expect(container.read(cartCountProvider), 0);
      verify(() => cart.get(pincode: any(named: 'pincode'))).called(1);
    });

    test('a next page does not put their list back', () async {
      final wishlist = _MockWishlist();
      final next = Completer<Paged<ProductCard>>();
      const more = PageMeta(currentPage: 1, lastPage: 2, total: 2);
      Paged<ProductCard> page(int id) => Paged(
            items: [ProductCard.fromJson({'id': id, 'name': 'Rose', 'slug': 'rose', 'price': money(100)})],
            meta: more,
          );
      when(() => wishlist.list(page: 1)).thenAnswer((_) async => page(1));
      when(() => wishlist.list(page: 2)).thenAnswer((_) => next.future);
      final container = containerFor([wishlistRepositoryProvider.overrideWithValue(wishlist)]);
      final list = container.listen(wishlistViewModelProvider, (_, _) {});
      await container.read(wishlistViewModelProvider.future);

      final loading = container.read(wishlistViewModelProvider.notifier).loadMore();
      final reload = Completer<Paged<ProductCard>>();
      when(() => wishlist.list(page: 1)).thenAnswer((_) => reload.future);
      (container.read(sessionViewModelProvider.notifier) as _FakeSession).become(userB);
      await container.pump();
      next.complete(page(2));
      await loading;
      // And one asked for while the list is on its way changes nothing either.
      await container.read(wishlistViewModelProvider.notifier).loadMore();
      expect(list.read().currentValue, isNull);

      reload.complete(page(3));
      await container.read(wishlistViewModelProvider.future);
      expect(list.read().value!.items.map((product) => product.id), [3]);
    });
  });

  test('the checkout choices of one customer do not reach the next', () async {
    final container = containerFor(const []);
    await container.read(sessionViewModelProvider.future);
    container.read(checkoutDraftProvider.notifier).setAddress(_address(10, 'A home'));

    final session = container.read(sessionViewModelProvider.notifier) as _FakeSession;
    session.updateUser(User.fromJson({...userJson(), 'name': 'Renamed'}));
    expect(container.read(checkoutDraftProvider).address?.recipientName, 'A home');

    session.become(userB);
    expect(container.read(checkoutDraftProvider).address, isNull);
  });

  test('a profile edit (same customer) does not reload customer data', () async {
    final container = containerFor(const []);
    await container.read(sessionViewModelProvider.future);
    container.listen(addressesViewModelProvider, (_, _) {});
    await container.read(addressesViewModelProvider.future);

    container.read(sessionViewModelProvider.notifier).updateUser(User.fromJson({...userJson(), 'name': 'Renamed'}));
    await container.pump();

    verify(addresses.list).called(1);
  });
}
