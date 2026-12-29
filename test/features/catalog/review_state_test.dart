import 'package:customer_florex_app/core/network/api_response.dart';
import 'package:customer_florex_app/features/app/presentation/router/app_routes.dart';
import 'package:customer_florex_app/features/catalog/domain/product_detail.dart';
import 'package:customer_florex_app/features/catalog/domain/review.dart';
import 'package:customer_florex_app/features/orders/domain/order_parts.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app_harness.dart';
import '../../support/fake_adapter.dart';
import '../../support/screen_api.dart';

/// The fake API, with the product page carrying [myReviewStatus].
class _StatusApi extends ScreenApi {
  _StatusApi({this.myReviewStatus, super.order});

  final String? myReviewStatus;

  @override
  Future<ApiResponse> get(String path, {Map<String, dynamic>? query}) async {
    final answer = await super.get(path, query: query);
    if (!path.startsWith('/products/') || path.endsWith('/reviews')) return answer;
    return ApiResponse(data: {...answer.object, 'my_review_status': myReviewStatus}, meta: answer.meta);
  }
}

const _slug = 'product-1';

final _writeButton = find.text('WRITE A REVIEW');

/// See review_form_screen_test: run out the product page's keep-alive timer.
Future<void> _drainKeepAlive(WidgetTester tester) async {
  await tester.pump(const Duration(minutes: 2, seconds: 1));
  await tester.pump();
}

Map<String, dynamic> _detailJson(Object? status) => {
      'product': {'id': 1, 'name': 'Red Roses', 'slug': _slug, 'sku': 'S1', 'is_available': true},
      'my_review_status': status,
    };

Map<String, dynamic> _lineJson({Object? isReviewed = _absent}) => {
      'product_name': 'Red Roses',
      'product_slug': _slug,
      'quantity': 1,
      'unit_price': money(149900),
      'line_total': money(149900),
      if (!identical(isReviewed, _absent)) 'is_reviewed': isReviewed,
    };

const _absent = Object();

void main() {
  group('parsing', () {
    test('my_review_status reads each state, and anything else as none', () {
      expect(ProductDetail.fromJson(_detailJson('pending')).myReviewStatus, MyReviewStatus.pending);
      expect(ProductDetail.fromJson(_detailJson('approved')).myReviewStatus, MyReviewStatus.approved);
      expect(ProductDetail.fromJson(_detailJson('rejected')).myReviewStatus, MyReviewStatus.rejected);
      expect(ProductDetail.fromJson(_detailJson(null)).myReviewStatus, isNull);
      expect(ProductDetail.fromJson(_detailJson('archived')).myReviewStatus, isNull);
      expect(ProductDetail.fromJson(_detailJson(1)).myReviewStatus, isNull);
      expect(ProductDetail.fromJson(_detailJson(null)..remove('my_review_status')).myReviewStatus, isNull);
    });

    test('an order item is reviewed only when is_reviewed is true', () {
      expect(OrderLine.fromJson(_lineJson(isReviewed: true)).isReviewed, isTrue);
      expect(OrderLine.fromJson(_lineJson(isReviewed: false)).isReviewed, isFalse);
      expect(OrderLine.fromJson(_lineJson(isReviewed: 'yes')).isReviewed, isFalse);
      expect(OrderLine.fromJson(_lineJson()).isReviewed, isFalse);
    });
  });

  group('product page button', () {
    for (final (status, label) in [
      ('pending', 'REVIEW SUBMITTED'),
      ('approved', 'YOU REVIEWED THIS PRODUCT'),
      ('rejected', 'YOU REVIEWED THIS PRODUCT'),
    ]) {
      testWidgets('a $status review reads "$label" and cannot be sent again', (tester) async {
        final app = await AppHarness.open(
          tester,
          Routes.productOf(_slug),
          api: _StatusApi(myReviewStatus: status),
          height: 3600,
        );

        await tester.ensureVisible(find.text(label));
        await tester.pump();
        await tester.tap(find.text(label));
        await AppHarness.settle(tester);

        expect(_writeButton, findsNothing);
        expect(app.location, Routes.productOf(_slug));
        await _drainKeepAlive(tester);
      });
    }

    testWidgets('no review yet offers one', (tester) async {
      await AppHarness.open(tester, Routes.productOf(_slug), api: _StatusApi(), height: 3600);

      await tester.ensureVisible(_writeButton);
      expect(_writeButton, findsOneWidget);
      await _drainKeepAlive(tester);
    });

    testWidgets('a guest is offered a review', (tester) async {
      await AppHarness.open(tester, Routes.productOf(_slug), api: _StatusApi(), signedIn: false, height: 3600);

      await tester.ensureVisible(_writeButton);
      expect(_writeButton, findsOneWidget);
      await _drainKeepAlive(tester);
    });
  });

  group('order details', () {
    Map<String, dynamic> delivered(Map<String, dynamic> line) => {
          'status': 'delivered',
          'status_label': 'Delivered',
          'items': [line],
        };

    testWidgets('a reviewed item reads "Reviewed"', (tester) async {
      final api = _StatusApi(order: delivered(_lineJson(isReviewed: true)));
      await AppHarness.open(tester, Routes.orderOf('FX10248'), api: api);
      await tester.ensureVisible(find.text('Red Roses'));

      expect(find.text('REVIEWED'), findsOneWidget);
      expect(_writeButton, findsNothing);
    });

    testWidgets('an item not reviewed, or with no flag, offers a review', (tester) async {
      final api = _StatusApi(order: delivered(_lineJson()));
      await AppHarness.open(tester, Routes.orderOf('FX10248'), api: api);
      await tester.ensureVisible(find.text('Red Roses'));

      expect(_writeButton, findsOneWidget);
      expect(find.text('REVIEWED'), findsNothing);
    });
  });
}
