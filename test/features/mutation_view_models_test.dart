import 'dart:async';

import 'package:customer_florex_app/core/error/failure.dart';
import 'package:customer_florex_app/features/addresses/domain/address.dart';
import 'package:customer_florex_app/features/addresses/domain/address_repository.dart';
import 'package:customer_florex_app/features/addresses/presentation/address_form_view_model.dart';
import 'package:customer_florex_app/features/addresses/presentation/addresses_view_model.dart';
import 'package:customer_florex_app/features/auth/domain/auth_repository.dart';
import 'package:customer_florex_app/features/auth/domain/user.dart';
import 'package:customer_florex_app/features/auth/presentation/auth_providers.dart';
import 'package:customer_florex_app/features/auth/presentation/profile_view_model.dart';
import 'package:customer_florex_app/features/auth/presentation/session_view_model.dart';
import 'package:customer_florex_app/features/cart/domain/cart.dart';
import 'package:customer_florex_app/features/cart/domain/cart_repository.dart';
import 'package:customer_florex_app/features/cart/presentation/cart_line_view_model.dart';
import 'package:customer_florex_app/features/cart/presentation/cart_providers.dart';
import 'package:customer_florex_app/features/cart/presentation/cart_view_model.dart';
import 'package:customer_florex_app/features/catalog/domain/catalog_repository.dart';
import 'package:customer_florex_app/features/catalog/domain/product_detail.dart';
import 'package:customer_florex_app/features/catalog/presentation/catalog_providers.dart';
import 'package:customer_florex_app/features/catalog/presentation/quick_add.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../support/fixtures.dart';
import '../support/screen_api.dart';

class _MockCart extends Mock implements CartRepository {}

class _NoOldCart implements CartMerger {
  @override
  Future<void> mergeGuestCart() async {}
}

class _MockCatalog extends Mock implements CatalogRepository {}

class _MockAddresses extends Mock implements AddressRepository {}

class _MockProfile extends Mock implements ProfileRepository {}

class _SignedIn extends SessionViewModel {
  @override
  Future<User?> build() async => User.fromJson(userJson());
}

const _invalid = ValidationFailure('Check the form.', fieldErrors: {
  'recipient_phone': ['That number is not valid.'],
  'name': ['Too short.'],
});

const _input = AddressInput(
  recipientName: 'Priya',
  recipientPhone: '9876543210',
  fullAddress: 'Flat 12',
  area: 'Gangapur Road',
  city: 'Nashik',
  landmark: '',
  district: 'Nashik',
  state: 'Maharashtra',
  pincode: '422013',
);

/// Mutation busy and failure state lives in view-models, not in widgets.
void main() {
  late _MockCart cart;

  setUpAll(() => registerFallbackValue(_input));

  setUp(() {
    cart = _MockCart();
    when(() => cart.get(pincode: any(named: 'pincode'))).thenAnswer((_) async => Cart.fromJson(cartJson()));
  });

  group('QuickAddViewModel', () {
    late _MockCatalog catalog;
    late ProviderContainer container;

    setUp(() async {
      catalog = _MockCatalog();
      final detail = ProductDetail.fromJson((await ScreenApi().get('/products/red-roses')).object);
      when(() => catalog.product(any())).thenAnswer((_) async => detail);
      container = ProviderContainer.test(overrides: [
        sessionViewModelProvider.overrideWith(_SignedIn.new),
        cartMergerProvider.overrideWithValue(_NoOldCart()),
        catalogRepositoryProvider.overrideWithValue(catalog),
        cartRepositoryProvider.overrideWithValue(cart),
      ]);
      container.listen(quickAddViewModelProvider, (_, _) {});
    });

    test('adds the product\'s preferred variant and clears its busy flag', () async {
      when(() => cart.add(any(), quantity: any(named: 'quantity'))).thenAnswer((_) async => Cart.fromJson(cartJson()));

      final adding = container.read(quickAddViewModelProvider.notifier).add('red-roses');
      expect(container.read(quickAddViewModelProvider), {'red-roses'});
      final failure = await adding;

      expect(failure, isNull);
      expect(container.read(quickAddViewModelProvider), isEmpty);
      verify(() => cart.add(any(), quantity: 1)).called(1);
    });

    test('adds the smallest quantity it is sold in, then one step more', () async {
      final product = (await ScreenApi().get('/products/red-roses')).object;
      final detail = ProductDetail.fromJson({
        ...product,
        'product': {
          ...product['product'] as Map<String, dynamic>,
          'variants': [
            {'id': 3, 'name': 'Bunch', 'sku': 'S3', 'min_quantity': 10, 'quantity_step': 7, 'max_quantity': 94},
          ],
        },
      });
      when(() => catalog.product(any())).thenAnswer((_) async => detail);
      when(() => cart.get(pincode: any(named: 'pincode'))).thenAnswer((_) async => const Cart.empty());
      // The server's cart after the first add: variant 3, ten of it.
      when(() => cart.add(3, quantity: any(named: 'quantity')))
          .thenAnswer((_) async => Cart.fromJson(cartJson(itemCount: 10)));
      container.listen(cartViewModelProvider, (_, _) {});
      await container.read(sessionViewModelProvider.future);
      await container.read(cartViewModelProvider.future);
      final vm = container.read(quickAddViewModelProvider.notifier);

      expect(await vm.add('red-roses'), isNull);
      verify(() => cart.add(3, quantity: 10)).called(1);

      expect(await vm.add('red-roses'), isNull);
      verify(() => cart.add(3, quantity: 7)).called(1);
    });

    test('a second tap while the first is travelling adds nothing more', () async {
      final pending = Completer<Cart>();
      when(() => cart.add(any(), quantity: any(named: 'quantity'))).thenAnswer((_) => pending.future);
      final vm = container.read(quickAddViewModelProvider.notifier);

      final first = vm.add('red-roses');
      expect(await vm.add('red-roses'), isNull);
      await Future<void>.delayed(Duration.zero);
      pending.complete(Cart.fromJson(cartJson()));
      await first;

      verify(() => cart.add(any(), quantity: 1)).called(1);
    });

    test('a failed product read is returned as a failure', () async {
      when(() => catalog.product(any())).thenThrow(const NotFoundFailure());

      expect(await container.read(quickAddViewModelProvider.notifier).add('gone'), isA<NotFoundFailure>());
      expect(container.read(quickAddViewModelProvider), isEmpty);
    });
  });

  group('CartLineEditViewModel', () {
    test('marks the line busy while it travels and returns the failure', () async {
      final pending = Completer<Cart>();
      when(() => cart.updateQuantity(7, 3)).thenAnswer((_) => pending.future);
      when(() => cart.remove(7)).thenThrow(const NetworkFailure());
      final container = ProviderContainer.test(overrides: [
        sessionViewModelProvider.overrideWith(_SignedIn.new),
        cartMergerProvider.overrideWithValue(_NoOldCart()),
        cartRepositoryProvider.overrideWithValue(cart),
      ]);
      final busy = container.listen(cartLineEditViewModelProvider, (_, _) {});
      final vm = container.read(cartLineEditViewModelProvider.notifier);

      final changing = vm.setQuantity(7, 3);
      expect(busy.read(), 7);
      pending.complete(Cart.fromJson(cartJson(itemCount: 3)));
      expect(await changing, isNull);
      expect(busy.read(), isNull);

      expect(await vm.remove(7), isA<NetworkFailure>());
      expect(busy.read(), isNull);
    });
  });

  group('AddressFormViewModel', () {
    late _MockAddresses addresses;
    late ProviderContainer container;

    setUp(() {
      addresses = _MockAddresses();
      when(addresses.list).thenAnswer((_) async => const []);
      container = ProviderContainer.test(overrides: [
        sessionViewModelProvider.overrideWith(_SignedIn.new),
        addressRepositoryProvider.overrideWithValue(addresses),
      ]);
      container.listen(addressFormViewModelProvider, (_, _) {});
    });

    test('a refused save keeps the failure with its field messages', () async {
      when(() => addresses.create(any())).thenThrow(_invalid);

      final failure = await container.read(addressFormViewModelProvider.notifier).save(_input);

      final state = container.read(addressFormViewModelProvider);
      expect(failure, _invalid);
      expect(state.isSaving, isFalse);
      expect(state.errorFor('recipient_phone'), 'That number is not valid.');
      expect(state.formFailure, isNull, reason: 'field errors belong to their fields');

      container.read(addressFormViewModelProvider.notifier).clearFailure();
      expect(container.read(addressFormViewModelProvider).failure, isNull);
    });

    test('editing updates the address and is busy until it lands', () async {
      final pending = Completer<Address>();
      when(() => addresses.update(5, any())).thenAnswer((_) => pending.future);

      final saving = container.read(addressFormViewModelProvider.notifier).save(_input, addressId: 5);
      expect(container.read(addressFormViewModelProvider).isSaving, isTrue);
      pending.complete(Address.fromJson(ScreenApi.address));

      expect(await saving, isNull);
      expect(container.read(addressFormViewModelProvider).isSaving, isFalse);
      verifyNever(() => addresses.create(any()));
    });
  });

  group('ProfileViewModel', () {
    test('keeps a refused save\'s failure, and a good save updates the session', () async {
      final profile = _MockProfile();
      final container = ProviderContainer.test(overrides: [
        sessionViewModelProvider.overrideWith(_SignedIn.new),
        profileRepositoryProvider.overrideWithValue(profile),
      ]);
      await container.read(sessionViewModelProvider.future);
      container.listen(profileViewModelProvider, (_, _) {});
      final vm = container.read(profileViewModelProvider.notifier);

      when(() => profile.update(name: any(named: 'name'), email: any(named: 'email'))).thenThrow(_invalid);
      await vm.save(name: 'A', email: 'asha@example.com');
      expect(container.read(profileViewModelProvider).errorFor('name'), 'Too short.');

      when(() => profile.update(name: any(named: 'name'), email: any(named: 'email')))
          .thenAnswer((_) async => User.fromJson({...userJson(), 'name': 'Asha Patil'}));
      expect(await vm.save(name: 'Asha Patil', email: 'asha@example.com'), isNull);
      expect(container.read(profileViewModelProvider).failure, isNull);
      expect(container.read(sessionViewModelProvider).value!.name, 'Asha Patil');
    });
  });
}
