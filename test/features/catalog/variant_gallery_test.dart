import 'package:customer_florex_app/core/network/api_response.dart';
import 'package:customer_florex_app/core/json/json_reader.dart';
import 'package:customer_florex_app/features/catalog/domain/product.dart';
import 'package:customer_florex_app/features/catalog/presentation/widgets/product_gallery.dart';
import 'package:customer_florex_app/features/catalog/presentation/widgets/product_variants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app_harness.dart';
import '../../support/fixtures.dart';
import '../../support/screen_api.dart';

const _productPhoto = 'https://img.test/product.jpg';

/// The product page, with photos for the first and third variants only.
class _VariantPhotosApi extends ScreenApi {
  @override
  Future<ApiResponse> get(String path, {Map<String, dynamic>? query}) async {
    final response = await super.get(path, query: query);
    if (!path.startsWith('/products/')) return response;
    final detail = response.object;
    final product = detail.obj('product');
    final variants = product['variants'] as List;
    const photos = [
      ['https://img.test/v0-a.jpg', 'https://img.test/v0-b.jpg'],
      <String>[],
      ['https://img.test/v2.jpg'],
    ];
    return ok({
      ...detail,
      'product': {
        ...product,
        'images': [
          {'url': _productPhoto, 'alt': 'Bouquet'},
        ],
        'variants': [
          for (final (i, v) in variants.indexed)
            {...(v as Map<String, dynamic>), 'images': photos[i], 'image': photos[i].firstOrNull},
        ],
      },
    });
  }
}

/// The big photo the gallery shows.
String? _galleryPhoto(WidgetTester tester) {
  final image = tester.widget<Image>(
    find.descendant(of: find.byType(ProductGallery), matching: find.byType(Image)).first,
  );
  return (image.image as NetworkImage).url;
}

Future<void> _pick(WidgetTester tester, String variant) async {
  await tester.tap(find.text(variant));
  await tester.pump();
}

void main() {
  test('variant images: in order, defensive, and the gallery falls back', () {
    final withPhotos = ProductVariant.fromJson({'id': 1, 'name': 'A', 'sku': 'S', 'images': ['a', 'b', 3, '']});
    final missing = ProductVariant.fromJson({'id': 2, 'name': 'B', 'sku': 'S'});
    final onlyImage = ProductVariant.fromJson({'id': 3, 'name': 'C', 'sku': 'S', 'images': null, 'image': 'c'});

    expect(withPhotos.imageUrls, ['a', 'b']);
    expect(missing.imageUrls, isEmpty);
    expect(onlyImage.imageUrls, ['c']);

    final product = Product.fromJson({
      'id': 1,
      'name': 'Roses',
      'slug': 'roses',
      'sku': 'R',
      'images': [
        {'url': 'p'},
      ],
      'variants': [
        {'id': 1, 'name': 'A', 'sku': 'S', 'images': ['a', 'b']},
      ],
    });
    expect(product.galleryFor(withPhotos).map((i) => i.url), ['a', 'b']);
    expect(product.galleryFor(missing).map((i) => i.url), ['p']);
    expect(product.galleryFor(null).map((i) => i.url), ['p']);
  });

  testWidgets('choosing a variant shows its photos; one without photos shows the product\'s', (tester) async {
    await AppHarness.open(tester, '/product/red-roses', api: _VariantPhotosApi());

    // The default (first) variant is in play and has its own photos.
    expect(_galleryPhoto(tester), 'https://img.test/v0-a.jpg');

    await _pick(tester, 'Deluxe');
    expect(_galleryPhoto(tester), 'https://img.test/v2.jpg');

    await _pick(tester, 'Two dozen stems');
    expect(_galleryPhoto(tester), _productPhoto, reason: 'no photos of its own: the product gallery');

    await tester.pump(const Duration(minutes: 3)); // productDetailProvider's keep-alive timer.
  });

  testWidgets('a variant tile shows its first photo', (tester) async {
    await AppHarness.open(tester, '/product/red-roses', api: _VariantPhotosApi());

    final tilePhotos = tester
        .widgetList<Image>(find.descendant(of: find.byType(ProductVariants), matching: find.byType(Image)))
        .map((image) => (image.image as NetworkImage).url);
    expect(tilePhotos, ['https://img.test/v0-a.jpg', 'https://img.test/v2.jpg']);

    await tester.pump(const Duration(minutes: 3));
  });
}
