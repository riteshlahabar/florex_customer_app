import 'package:customer_florex_app/core/json/json_reader.dart';
import 'package:customer_florex_app/core/types/money.dart';
import 'package:customer_florex_app/core/types/sale_unit.dart';
import 'package:customer_florex_app/features/cart/domain/cart.dart';
import 'package:customer_florex_app/features/catalog/domain/product.dart';
import 'package:customer_florex_app/features/catalog/domain/product_card.dart';
import 'package:customer_florex_app/features/orders/domain/order_parts.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_adapter.dart';
import '../../support/fixtures.dart';

const _bundle = {'unit': 'bundle', 'unit_label': 'bundle', 'unit_label_plural': 'bundles'};

void main() {
  group('parsing', () {
    test('missing or malformed means a piece', () {
      expect(SaleUnit.fromJson(null), SaleUnit.piece);
      expect(SaleUnit.fromJson({}), SaleUnit.piece);
      expect(SaleUnit.fromJson({'unit': 3, 'unit_label': '  '}), SaleUnit.piece);
    });

    test('a known unit keeps the server labels, or fills its own', () {
      expect(SaleUnit.fromJson(_bundle), const SaleUnit(key: 'bundle', label: 'bundle', plural: 'bundles'));
      expect(SaleUnit.fromJson({'unit': 'kg'}), const SaleUnit(key: 'kg', label: 'kg', plural: 'kg'));
      expect(SaleUnit.fromJson({'unit': 'bunch'}).plural, 'bunches');
    });

    test('an unknown unit uses the labels sent, and is a piece without them', () {
      final tray = SaleUnit.fromJson({'unit': 'tray', 'unit_label': 'tray', 'unit_label_plural': 'trays'});
      expect(tray, const SaleUnit(key: 'tray', label: 'tray', plural: 'trays'));
      expect(SaleUnit.fromJson({'unit': 'tray', 'unit_label': 'tray'}).plural, 'tray');
      expect(SaleUnit.fromJson({'unit': 'tray'}), SaleUnit.piece);
    });

    test('every model reads it, and missing is a piece', () {
      final variant = ProductVariant.fromJson({'id': 1, 'name': 'A', 'sku': 'S', ..._bundle});
      expect(variant.unit.label, 'bundle');
      expect(ProductVariant.fromJson({'id': 1, 'name': 'A', 'sku': 'S'}).unit, SaleUnit.piece);

      final card = {'id': 1, 'name': 'R', 'slug': 'r', 'rating': null, 'is_available': true};
      expect(ProductCard.fromJson({...card, 'unit': 'kg'}).unit.label, 'kg');
      expect(ProductCard.fromJson(card).unit, SaleUnit.piece);

      final cart = cartJson();
      final item = (cart['items'] as List).cast<Map<String, dynamic>>().first;
      expect(Cart.fromJson(cart).lines.single.unit, SaleUnit.piece);
      item['variant'] = {...item.obj('variant'), ..._bundle};
      expect(Cart.fromJson(cart).lines.single.unit.label, 'bundle');

      final line = {'product_name': 'R', 'quantity': 2, 'unit_price': money(100), 'line_total': money(200)};
      expect(OrderLine.fromJson(line).unit, SaleUnit.piece);
      expect(OrderLine.fromJson({...line, 'unit': 'dozen'}).unit.plural, 'dozens');
    });
  });

  group('formatting', () {
    const price = Money(paise: 50000, display: '₹500');
    final bundle = SaleUnit.fromJson(_bundle);
    final kg = SaleUnit.fromJson({'unit': 'kg'});

    test('a unit price', () {
      expect(bundle.price(price), '₹500 / bundle');
      expect(kg.price(price), '₹500 / kg');
      expect(SaleUnit.piece.price(price), '₹500 / piece');
    });

    test('a quantity is singular for one and plural otherwise; kg stays kg', () {
      expect(SaleUnit.piece.quantity(1), '1 piece');
      expect(SaleUnit.piece.quantity(3), '3 pieces');
      expect(bundle.quantity(2), '2 bundles');
      expect(kg.quantity(1), '1 kg');
      expect(kg.quantity(3), '3 kg');
    });
  });
}
