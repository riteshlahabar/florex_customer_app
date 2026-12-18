import 'package:customer_florex_app/core/error/error_code.dart';
import 'package:customer_florex_app/core/error/error_mapper.dart';
import 'package:customer_florex_app/core/error/failure.dart';
import 'package:customer_florex_app/core/presentation/checkout_flow_step.dart';
import 'package:customer_florex_app/core/presentation/widgets/florex_buttons.dart';
import 'package:customer_florex_app/core/presentation/widgets/florex_field.dart';
import 'package:customer_florex_app/core/presentation/widgets/step_indicator.dart';
import 'package:customer_florex_app/core/theme/app_colors.dart';
import 'package:customer_florex_app/core/theme/app_theme.dart';
import 'package:customer_florex_app/features/cart/domain/cart.dart';
import 'package:customer_florex_app/features/cart/presentation/stock_refusal.dart';
import 'package:customer_florex_app/features/cart/presentation/widgets/cart_summary.dart';
import 'package:customer_florex_app/features/delivery/domain/delivery_models.dart';
import 'package:customer_florex_app/features/delivery/presentation/widgets/delivery_slot_tile.dart';
import 'package:customer_florex_app/features/orders/domain/order_payment.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/fake_adapter.dart';
import '../support/fixtures.dart';

Widget _app(Widget child) => MaterialApp(theme: AppTheme.build(), home: Scaffold(body: child));

Cart _cart({int deliveryPaise = 0}) {
  final json = cartJson();
  (json['totals'] as Map<String, dynamic>)['delivery_charge'] = money(deliveryPaise);
  return Cart.fromJson(json);
}

/// Fixes from the phone test of the customer app.
void main() {
  group('checkout step numbers', () {
    test('come from one definition of four steps', () {
      expect(CheckoutFlowStep.values.map((s) => s.label), ['Cart', 'Address', 'Schedule', 'Payment']);
      expect(CheckoutFlowStep.address.position, 'Step 2 of 4');
      expect(CheckoutFlowStep.schedule.position, 'Step 3 of 4');
      expect(CheckoutFlowStep.payment.position, 'Step 4 of 4');
    });

    for (final (location, step) in [
      ('/checkout/address', CheckoutFlowStep.address),
      ('/checkout/schedule', CheckoutFlowStep.schedule),
    ]) {
      testWidgets('$location heads itself ${step.position}, as the stepper does', (tester) async {
        await AppHarness.open(tester, location);

        expect(find.text(step.position), findsOneWidget);
        expect(find.textContaining('of 3'), findsNothing);
        final indicator = tester.widget<StepIndicator>(find.byType(StepIndicator));
        expect(indicator.steps.length, CheckoutFlowStep.values.length);
        expect(indicator.currentIndex, step.index);
      });
    }
  });

  group('cart delivery charge', () {
    testWidgets('not quoted yet: "Calculated at checkout", never ₹0, total before delivery', (tester) async {
      await tester.pumpWidget(_app(SingleChildScrollView(child: CartSummary(cart: _cart()))));

      expect(find.text('Calculated at checkout'), findsOneWidget);
      expect(find.text('₹0'), findsNothing);
      expect(find.text('Total before delivery'), findsOneWidget);
      expect(find.text('Total'), findsNothing);
    });

    testWidgets('a quoted charge is shown as the server sent it', (tester) async {
      await tester.pumpWidget(_app(SingleChildScrollView(child: CartSummary(cart: _cart(deliveryPaise: 5000)))));

      expect(find.text('₹50'), findsOneWidget);
      expect(find.text('Calculated at checkout'), findsNothing);
    });
  });

  group('disabled buttons', () {
    testWidgets('an out-of-stock card button is muted, untappable and says so', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(_app(const SizedBox(
        width: 120,
        child: CardActionButton(label: 'Out of Stock', isFilled: true, onPressed: null),
      )));

      final material = tester.widget<Material>(
        find.descendant(of: find.byType(CardActionButton), matching: find.byType(Material)),
      );
      expect(material.color, isNot(AppColors.plum), reason: 'must not look like a live dark button');
      expect(tester.widget<InkWell>(find.byType(InkWell)).onTap, isNull);
      expect(
        tester.getSemantics(find.byType(CardActionButton)),
        matchesSemantics(label: 'Out of Stock, unavailable', isButton: true, hasEnabledState: true),
      );
      semantics.dispose();
    });

    testWidgets('a live card button stays plum and tappable', (tester) async {
      var taps = 0;
      await tester.pumpWidget(_app(SizedBox(
        width: 120,
        child: CardActionButton(label: 'Add to cart', isFilled: true, onPressed: () => taps++),
      )));

      await tester.tap(find.text('ADD TO CART'));
      expect(taps, 1);
    });

    test('a disabled outlined button drops the plum border', () {
      final side = AppTheme.build().outlinedButtonTheme.style!.side!;
      expect(side.resolve({WidgetState.disabled})!.color, isNot(AppColors.plum));
      expect(side.resolve(<WidgetState>{})!.color, AppColors.plum);
    });
  });

  group('delivery slot selection', () {
    const slot = DeliverySlot(id: 4, label: '9 AM - 12 PM', date: '24-12-2026', remaining: 3, isAvailable: true);

    testWidgets('the selected slot is filled and ticked', (tester) async {
      await tester.pumpWidget(_app(DeliverySlotTile(slot: slot, isSelected: true, onTap: () {})));

      expect(find.byIcon(Icons.check_circle), findsOneWidget);
      expect(find.text('Selected'), findsOneWidget);
      final box = tester.widget<Container>(
        find.descendant(of: find.byType(DeliverySlotTile), matching: find.byType(Container)).first,
      );
      expect((box.decoration! as BoxDecoration).color, isNot(AppColors.card));
    });

    testWidgets('an unselected slot has no tick and shows what is left', (tester) async {
      var taps = 0;
      await tester.pumpWidget(_app(DeliverySlotTile(slot: slot, isSelected: false, onTap: () => taps++)));

      expect(find.byIcon(Icons.check_circle), findsNothing);
      expect(find.text('3 left'), findsOneWidget);
      await tester.tap(find.text('9 AM - 12 PM'));
      expect(taps, 1);
    });
  });

  group('stock refusals in the cart', () {
    final line = _cart().lines.single;
    BusinessRuleFailure outOfStock(int available) =>
        BusinessRuleFailure(ErrorCode.outOfStock, 'Only 1 of Red Roses left. Please reduce the quantity.', available: available);

    test('none left: out of stock and remove, never "reduce"', () {
      final refusal = StockRefusal.of(outOfStock(0), line);
      expect(refusal, isA<SoldOut>());
      expect(refusal!.message, contains('out of stock'));
      expect(refusal.message, contains('Remove'));
      expect(refusal.message, isNot(contains('reduce')));
    });

    test('at the most there is: no "reduce" on a line of 1', () {
      final refusal = StockRefusal.of(outOfStock(1), line);
      expect(refusal, isA<OnlyFewLeft>());
      expect(refusal!.message, isNot(contains('reduce')));
    });

    test('another failure is left alone', () {
      expect(StockRefusal.of(const NetworkFailure(), line), isNull);
    });

    test('the mapper keeps the server\'s available count', () {
      final failure = const ErrorMapper().fromResponse(422, {
        'error': {'code': 'OUT_OF_STOCK', 'message': 'Red Roses is out of stock.', 'available': 0},
      }, null);
      expect(failure, isA<BusinessRuleFailure>().having((f) => f.available, 'available', 0));
    });
  });

  test('a required PIN code keeps its capitals', () {
    expect(requiredMessageFor('PIN code'), 'Please enter your PIN code.');
    expect(requiredMessageFor('City / Village'), 'Please enter your city / village.');
  });

  test('cash on delivery is said once on the order card', () {
    final payment = OrderPayment.fromJson(const {'payment_method': 'cod', 'payment_status': 'pending'});
    expect(payment.statusLabel, 'Pay cash on delivery');
    expect(payment.methodNote, isNull);

    final online = OrderPayment.fromJson(const {'payment_method': 'razorpay', 'payment_status': 'paid'});
    expect(online.methodNote, 'Online payment');
  });
}
