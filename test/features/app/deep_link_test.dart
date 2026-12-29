import 'package:customer_florex_app/features/app/presentation/router/app_routes.dart';
import 'package:customer_florex_app/features/app/presentation/router/deep_link.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String open(String link) => deepLinkLocation(Uri.parse(link), host: 'store.test');

  test('a link to a page of the store opens that page', () {
    expect({
      for (final path in ['/', '/shop', '/offers', '/product/red-roses', '/category/roses', '/account/orders/FX10001'])
        path: open('https://store.test$path'),
    }, {
      '/': Routes.home,
      '/shop': Routes.shop,
      '/offers': Routes.offers,
      '/product/red-roses': Routes.productOf('red-roses'),
      '/category/roses': Routes.categoryOf('roses'),
      '/account/orders/FX10001': Routes.orderOf('FX10001'),
    });
  });

  test('only the path is read, so a link carries no page to go on to', () {
    expect(open('https://store.test/cart?return_to=/checkout#code=123456'), Routes.cart);
  });

  test('another host, another scheme and pages the app must not open lead Home', () {
    for (final link in [
      'https://evil.test/product/red-roses',
      'http://store.test/product/red-roses',
      'https://store.test@evil.test/shop',
      'https://user@store.test/shop',
      'https://store.test:8443/shop',
      'https://store.test/checkout',
      'https://store.test/admin/orders',
      'https://store.test/delete-account',
      'https://store.test/payment/FX10001',
    ]) {
      expect(open(link), Routes.home, reason: link);
    }
  });
}
