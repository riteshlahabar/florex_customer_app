import 'package:customer_florex_app/core/error/error_code.dart';
import 'package:customer_florex_app/core/error/failure.dart';
import 'package:customer_florex_app/core/theme/app_theme.dart';
import 'package:customer_florex_app/features/auth/domain/user.dart';
import 'package:customer_florex_app/features/auth/presentation/session_view_model.dart';
import 'package:customer_florex_app/features/cart/domain/cart.dart';
import 'package:customer_florex_app/features/cart/domain/cart_repository.dart';
import 'package:customer_florex_app/features/cart/presentation/cart_providers.dart';
import 'package:customer_florex_app/features/cart/presentation/cart_view_model.dart';
import 'package:customer_florex_app/features/cart/presentation/widgets/cart_line_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/fixtures.dart';

class _MockCart extends Mock implements CartRepository {}

class _NoOldCart implements CartMerger {
  @override
  Future<void> mergeGuestCart() async {}
}

class _SignedIn extends SessionViewModel {
  @override
  Future<User?> build() async => User.fromJson(userJson());
}

/// The usual cart, its one line sold from 10 in steps of 5, 12 stems a bunch.
Map<String, dynamic> _cartJson({required int quantity, bool? isAllowed}) {
  final json = cartJson(itemCount: quantity);
  final line = (json['items'] as List).single as Map<String, dynamic>;
  line['variant'] = {
    ...line['variant'] as Map<String, dynamic>,
    'unit': 'bunch',
    'unit_label': 'bunch',
    'unit_label_plural': 'bunches',
    'min_quantity': 10,
    'quantity_step': 5,
    'max_quantity': 95,
    'stems_per_pack': 12,
  };
  if (isAllowed != null) line['is_quantity_allowed'] = isAllowed;
  return json;
}

void main() {
  test('a line whose quantity no longer fits blocks checkout; a missing flag does not', () {
    expect(Cart.fromJson(_cartJson(quantity: 10)).canCheckout, isTrue);
    expect(Cart.fromJson(_cartJson(quantity: 3, isAllowed: false)).canCheckout, isFalse);
  });

  group('the cart line', () {
    late List<int> asked;

    Future<void> show(WidgetTester tester, Map<String, dynamic> json) async {
      asked = [];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(),
          home: Scaffold(
            body: CartLineTile(line: Cart.fromJson(json).lines.single, onQuantityChanged: asked.add, onRemove: () {}),
          ),
        ),
      );
    }

    testWidgets('moves by the step, stops at the minimum and says how it is sold', (tester) async {
      await show(tester, _cartJson(quantity: 10));

      expect(find.text('Minimum 10, then in steps of 5. 12 stems in each bunch.'), findsOneWidget);
      await tester.tap(find.byTooltip('Decrease quantity'));
      await tester.tap(find.byTooltip('Increase quantity'));
      expect(asked, [15]);
      expect(find.textContaining('Please change this quantity'), findsNothing);
    });

    testWidgets('stops at the largest', (tester) async {
      await show(tester, _cartJson(quantity: 95));

      await tester.tap(find.byTooltip('Increase quantity'));
      await tester.tap(find.byTooltip('Decrease quantity'));
      expect(asked, [90]);
    });

    testWidgets('asks for a new quantity when the rule changed after it was added', (tester) async {
      await show(tester, _cartJson(quantity: 3, isAllowed: false));

      expect(find.text('Please change this quantity before checkout.'), findsOneWidget);
      await tester.tap(find.byTooltip('Increase quantity'));
      expect(asked, [10]);
    });
  });

  test('a refused quantity is reported, and the cart is read again with the new rule', () async {
    final repository = _MockCart();
    var reads = 0;
    when(() => repository.get(pincode: any(named: 'pincode'))).thenAnswer(
      (_) async => Cart.fromJson(reads++ == 0 ? cartJson(itemCount: 2) : _cartJson(quantity: 2, isAllowed: false)),
    );
    when(() => repository.updateQuantity(7, 3)).thenThrow(
      const BusinessRuleFailure(ErrorCode.quantityNotAllowed, 'Minimum 10, then in steps of 5.'),
    );
    final container = ProviderContainer.test(overrides: [
      sessionViewModelProvider.overrideWith(_SignedIn.new),
      cartMergerProvider.overrideWithValue(_NoOldCart()),
      cartRepositoryProvider.overrideWithValue(repository),
    ]);
    container.listen(cartViewModelProvider, (_, _) {});
    await container.read(sessionViewModelProvider.future);
    await container.read(cartViewModelProvider.future);

    final failure = await container.read(cartViewModelProvider.notifier).setQuantity(7, 3);

    expect(failure?.message, 'Minimum 10, then in steps of 5.');
    expect(container.read(cartViewModelProvider).value!.lines.single.quantityRule.min, 10);
  });
}
