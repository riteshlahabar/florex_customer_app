import 'package:customer_florex_app/core/error/error_code.dart';
import 'package:customer_florex_app/core/error/failure.dart';
import 'package:customer_florex_app/core/network/api_response.dart';
import 'package:customer_florex_app/features/app/presentation/router/app_routes.dart';
import 'package:customer_florex_app/features/catalog/presentation/screens/review_form_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app_harness.dart';
import '../../support/fake_adapter.dart';
import '../../support/screen_api.dart';

/// The fake API, with the review endpoint answering as a test says.
class _ReviewApi extends ScreenApi {
  _ReviewApi({this.refusal, super.order});

  final Failure? refusal;

  @override
  Future<ApiResponse> post(String path, {Object? body, Map<String, dynamic>? query}) async {
    if (!path.endsWith('/reviews')) return super.post(path, body: body, query: query);
    posted[path] = body;
    if (refusal case final Failure failure) throw failure;
    return ApiResponse(data: const {'status': 'pending', 'is_verified': false}, meta: const {});
  }
}

const _slug = 'product-1';
const _reviewsPath = '/products/$_slug/reviews';

final _writeButton = find.text('WRITE A REVIEW');
final _submitButton = find.text('SUBMIT REVIEW');

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target);
  await AppHarness.settle(tester);
}

/// `productDetailProvider` keeps a product alive for two minutes with a timer
/// flutter_test would flag as outliving the tree; run it out after the checks.
Future<void> _drainKeepAlive(WidgetTester tester) async {
  await tester.pump(const Duration(minutes: 2, seconds: 1));
  await tester.pump();
}

Future<void> _openForm(WidgetTester tester, _ReviewApi api) =>
    AppHarness.open(tester, Routes.reviewOf(_slug, productName: 'Red Roses'), api: api);

/// Fills the form: [stars] of five, and a comment.
Future<void> _fill(WidgetTester tester, {int stars = 4, String comment = 'Fresh and beautiful.'}) async {
  await tester.tap(find.bySemanticsLabel(stars == 1 ? '1 star' : '$stars stars'));
  await tester.enterText(find.byType(TextFormField), comment);
  await tester.pump();
}

void main() {
  testWidgets('the form asks for a rating and a real comment before sending anything', (tester) async {
    final api = _ReviewApi();
    await _openForm(tester, api);

    expect(find.text('Red Roses'), findsOneWidget);
    for (var star = 1; star <= 5; star++) {
      expect(find.bySemanticsLabel(star == 1 ? '1 star' : '$star stars'), findsOneWidget);
    }

    await _tap(tester, _submitButton);
    expect(find.text('Please choose a rating.'), findsOneWidget);

    await _fill(tester, stars: 2, comment: 'ok');
    await _tap(tester, _submitButton);
    expect(find.text('Please choose a rating.'), findsNothing);
    expect(find.text('Please write at least a few words.'), findsOneWidget);
    expect(api.posted.containsKey(_reviewsPath), isFalse);
  });

  testWidgets('a review sent from the product page thanks the customer and the button changes', (tester) async {
    final api = _ReviewApi();
    final app = await AppHarness.open(tester, Routes.productOf(_slug), api: api, height: 3600);

    await _tap(tester, _writeButton);
    expect(app.location, '${Routes.review}/$_slug');

    await _fill(tester, stars: 5);
    await _tap(tester, _submitButton);

    expect(api.posted[_reviewsPath], {'rating': 5, 'body': 'Fresh and beautiful.'});
    expect(find.text(reviewThanksMessage), findsOneWidget);
    expect(app.location, Routes.productOf(_slug));
    await tester.ensureVisible(find.text('REVIEW SUBMITTED'));
    expect(_writeButton, findsNothing);
    await _drainKeepAlive(tester);
  });

  testWidgets('server field errors are shown on their fields', (tester) async {
    final api = _ReviewApi(
      refusal: const ValidationFailure('Check the form.', fieldErrors: {
        'body': ['Please keep your review under 2,000 characters.'],
      }),
    );
    await _openForm(tester, api);

    await _fill(tester);
    await _tap(tester, _submitButton);

    expect(find.text('Please keep your review under 2,000 characters.'), findsOneWidget);
    expect(find.text(reviewThanksMessage), findsNothing);
  });

  testWidgets('a second review of the same product gets a friendly message', (tester) async {
    final api = _ReviewApi(
      refusal: const BusinessRuleFailure(ErrorCode.reviewAlreadySubmitted, 'REVIEW_ALREADY_SUBMITTED'),
    );
    final app = await AppHarness.open(tester, Routes.productOf(_slug), api: api, height: 3600);

    await _tap(tester, _writeButton);
    await _fill(tester);
    await _tap(tester, _submitButton);

    expect(find.text(reviewDuplicateMessage), findsOneWidget);
    expect(app.location, Routes.productOf(_slug));
    await tester.ensureVisible(find.text('REVIEW SUBMITTED'));
    await _drainKeepAlive(tester);
  });

  testWidgets('a guest is sent to sign-in instead of the form', (tester) async {
    final app = await AppHarness.open(tester, Routes.productOf(_slug), api: _ReviewApi(), signedIn: false);

    await _tap(tester, _writeButton);

    expect(app.location, Routes.signIn);
    await _drainKeepAlive(tester);
  });

  group('order details', () {
    final line = {
      'product_name': 'Red Roses',
      'product_slug': _slug,
      'quantity': 1,
      'unit_price': money(149900),
      'line_total': money(149900),
    };

    testWidgets('a delivered order offers a review for each item', (tester) async {
      final api = _ReviewApi(order: {
        'status': 'delivered',
        'status_label': 'Delivered',
        'items': [line],
      });
      final app = await AppHarness.open(tester, Routes.orderOf('FX10248'), api: api);

      await _tap(tester, _writeButton);

      expect(app.location, '${Routes.review}/$_slug');
      expect(find.text('Red Roses'), findsOneWidget);
    });

    testWidgets('an order not yet delivered offers no review', (tester) async {
      final api = _ReviewApi(order: {'items': [line]});
      await AppHarness.open(tester, Routes.orderOf('FX10248'), api: api);
      // The line is built and on screen, so its absence is real.
      await tester.ensureVisible(find.text('Red Roses'));

      expect(_writeButton, findsNothing);
    });
  });
}
