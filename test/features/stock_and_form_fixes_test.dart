import 'package:customer_florex_app/core/presentation/widgets/florex_field.dart';
import 'package:customer_florex_app/core/presentation/widgets/florex_form.dart';
import 'package:customer_florex_app/core/theme/app_theme.dart';
import 'package:customer_florex_app/features/cart/domain/cart.dart';
import 'package:customer_florex_app/features/cart/presentation/widgets/cart_line_tile.dart';
import 'package:customer_florex_app/features/catalog/domain/category.dart';
import 'package:customer_florex_app/features/catalog/domain/product.dart';
import 'package:customer_florex_app/features/catalog/domain/product_card.dart';
import 'package:customer_florex_app/features/catalog/presentation/widgets/product_buy_actions.dart';
import 'package:customer_florex_app/features/catalog/presentation/widgets/stock_labels.dart';
import 'package:customer_florex_app/features/content/domain/home_section.dart';
import 'package:customer_florex_app/features/content/presentation/widgets/home_category_grid.dart';
import 'package:customer_florex_app/features/delivery/presentation/widgets/pincode_check_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fixtures.dart';

Map<String, dynamic> _cardJson({Object? inStock = _missing, bool available = true}) => {
      'id': 1,
      'name': 'Red Roses',
      'slug': 'red-roses',
      'is_available': available,
      if (!identical(inStock, _missing)) 'is_in_stock': inStock,
    };

const _missing = Object();

Map<String, dynamic> _variantJson(int id, {bool isDefault = false, bool? inStock}) => {
      'id': id,
      'name': 'Option $id',
      'sku': 'SKU-$id',
      'is_default': isDefault,
      'is_in_stock': ?inStock,
    };

Widget _app(Widget child) => MaterialApp(theme: AppTheme.build(), home: Scaffold(body: child));

void main() {
  group('is_in_stock', () {
    test('a product card without the flag is in stock', () {
      final card = ProductCard.fromJson(_cardJson());
      expect(card.isInStock, isTrue);
      expect(card.canBuy, isTrue);
      expect(card.notBuyableLabel, isNull);
      expect(card.addLabel, 'Add to cart');
    });

    test('a sold-out product card says Out of Stock and cannot be bought', () {
      final card = ProductCard.fromJson(_cardJson(inStock: false));
      expect(card.canBuy, isFalse);
      expect(card.notBuyableLabel, 'Out of Stock');
      expect(card.addLabel, 'Out of Stock');
    });

    test('an unavailable product still says Sold out', () {
      final card = ProductCard.fromJson(_cardJson(inStock: false, available: false));
      expect(card.notBuyableLabel, 'Sold out');
    });

    test('the product page offers an in-stock option before a sold-out default', () {
      final product = Product.fromJson({
        'id': 1,
        'name': 'Red Roses',
        'slug': 'red-roses',
        'sku': 'RR',
        'is_available': true,
        'variants': [
          _variantJson(1, isDefault: true, inStock: false),
          _variantJson(2),
        ],
      });
      expect(product.isInStock, isTrue);
      expect(product.variants.first.isInStock, isFalse);
      expect(product.variants.last.isInStock, isTrue, reason: 'missing means in stock');
      expect(product.preferredVariant?.id, 2);
      expect(product.isInStockFor(product.variants.first), isFalse);
    });

    test('a sold-out cart line blocks checkout; a missing flag does not', () {
      final json = cartJson();
      expect(Cart.fromJson(json).canCheckout, isTrue);

      (json['items'] as List).cast<Map<String, dynamic>>().first['is_in_stock'] = false;
      final cart = Cart.fromJson(json);
      expect(cart.lines.single.isInStock, isFalse);
      expect(cart.hasOutOfStockItems, isTrue);
      expect(cart.canCheckout, isFalse);
    });

    testWidgets('the cart line says Out of Stock and cannot be increased', (tester) async {
      final json = cartJson();
      (json['items'] as List).cast<Map<String, dynamic>>().first['is_in_stock'] = false;
      final line = Cart.fromJson(json).lines.single;

      var changed = false;
      await tester.pumpWidget(_app(CartLineTile(
        line: line,
        onQuantityChanged: (_) => changed = true,
        onRemove: () {},
      )));

      expect(find.textContaining('Out of Stock'), findsOneWidget);
      await tester.tap(find.byTooltip('Increase quantity'));
      expect(changed, isFalse);
    });

    testWidgets('an out-of-stock option disables buying on the product page', (tester) async {
      var added = false;
      await tester.pumpWidget(_app(ProductBuyActions(
        isAvailable: true,
        isInStock: false,
        isSaved: false,
        isSaving: false,
        isAdding: false,
        isBuying: false,
        buyLabel: 'Buy now',
        onSave: () {},
        onAddToCart: () => added = true,
        onBuyNow: () => added = true,
      )));

      expect(find.text('OUT OF STOCK'), findsOneWidget);
      expect(find.text('BUY NOW'), findsNothing);
      await tester.tap(find.text('ADD TO CART'));
      expect(added, isFalse);
    });
  });

  group('form fields', () {
    test('the required message never says "your your"', () {
      expect(requiredMessageFor('Your name'), 'Please enter your name.');
      expect(requiredMessageFor('Phone number'), 'Please enter your phone number.');
    });

    testWidgets("the server's message goes once the field is edited", (tester) async {
      final form = GlobalKey<FlorexFormState>();
      final controller = TextEditingController(text: 'taken@example.com');
      await tester.pumpWidget(_app(FlorexForm(
        key: form,
        child: FlorexField(label: 'Email', controller: controller, serverError: 'Already taken.'),
      )));

      form.currentState!.validateAndReveal();
      await tester.pumpAndSettle();
      expect(find.text('Already taken.'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'new@example.com');
      await tester.pump();
      expect(find.text('Already taken.'), findsNothing);
    });

    testWidgets('revealing an invalid field keeps its label on screen', (tester) async {
      final form = GlobalKey<FlorexFormState>();
      await tester.pumpWidget(_app(FlorexForm(
        key: form,
        child: SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: 1500),
              FlorexField(label: 'Landmark', controller: TextEditingController(), isRequired: true),
              const SizedBox(height: 1500),
            ],
          ),
        ),
      )));

      form.currentState!.validateAndReveal();
      await tester.pumpAndSettle();

      final label = tester.getRect(find.textContaining('Landmark', findRichText: true).first);
      expect(label.top, greaterThanOrEqualTo(0));
      expect(label.bottom, lessThanOrEqualTo(tester.view.physicalSize.height / tester.view.devicePixelRatio));
      expect(find.text('Please enter your landmark.'), findsOneWidget);
    });
  });

  testWidgets('the CHANGE sheet is only as tall as the panel', (tester) async {
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        theme: AppTheme.build(),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showPincodeSheet(context),
              child: const Text('CHANGE'),
            ),
          ),
        ),
      ),
    ));

    await tester.tap(find.text('CHANGE'));
    await tester.pumpAndSettle();

    final screen = tester.getSize(find.byType(Scaffold).first).height;
    expect(tester.getSize(find.byType(PincodeCheckPanel)).height, lessThan(screen / 2));
  });

  testWidgets('an odd last category spans the full row', (tester) async {
    const categories = [
      Category(id: 1, name: 'Roses', slug: 'roses'),
      Category(id: 2, name: 'Lilies', slug: 'lilies'),
      Category(id: 3, name: 'Orchids', slug: 'orchids'),
      Category(id: 4, name: 'Tulips', slug: 'tulips'),
      Category(id: 5, name: 'Daisies', slug: 'daisies'),
    ];
    await tester.pumpWidget(_app(const SingleChildScrollView(
      child: HomeCategoryGrid(section: CategoryGridSection(id: 1, categories: categories)),
    )));

    final first = tester.getSize(find.ancestor(of: find.text('Roses'), matching: find.byType(GestureDetector)).first);
    final last = tester.getSize(find.ancestor(of: find.text('Daisies'), matching: find.byType(GestureDetector)).first);
    expect(last.width, greaterThan(first.width * 1.9));
    expect(last.height, moreOrLessEquals(first.height, epsilon: 0.5));
  });
}
