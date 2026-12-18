import 'package:customer_florex_app/core/di/core_providers.dart';
import 'package:customer_florex_app/core/error/failure.dart';
import 'package:customer_florex_app/core/network/api_response.dart';
import 'package:customer_florex_app/core/presentation/widgets/florex_field.dart';
import 'package:customer_florex_app/features/addresses/domain/address.dart';
import 'package:customer_florex_app/features/addresses/presentation/screens/address_form_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../support/fixtures.dart';
import '../../support/screen_api.dart';

/// A server that knows where PIN 422001 is and remembers what it was sent.
class _AddressApi extends ScreenApi {
  _AddressApi({this.saved = ScreenApi.address, this.refusal});

  final Map<String, Object?> saved;
  final Failure? refusal;
  Map<String, dynamic>? sent;

  @override
  Future<ApiResponse> get(String path, {Map<String, dynamic>? query}) async => switch (path) {
        '/addresses' => ok([saved]),
        '/delivery/check/422001' || '/delivery/check/422013' => ok({
            'pincode': path.split('/').last,
            'is_serviceable': true,
            'area_name': 'Nashik City',
            'district': 'Nashik',
            'state': 'Maharashtra',
            'delivery_charge': {'paise': 5000, 'display': '₹50'},
          }),
        _ => super.get(path, query: query),
      };

  @override
  Future<ApiResponse> post(String path, {Object? body, Map<String, dynamic>? query}) => _write(body);

  @override
  Future<ApiResponse> patch(String path, {Object? body, Map<String, dynamic>? query}) => _write(body);

  Future<ApiResponse> _write(Object? body) async {
    sent = body! as Map<String, dynamic>;
    if (refusal case final Failure failure) throw failure;
    return ok(saved);
  }
}

void main() {
  Future<void> open(WidgetTester tester, _AddressApi api, {int? id}) async {
    tester.view
      ..physicalSize = const Size(430, 3000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // Saving goes back to the screen before, so there has to be one.
    final router = GoRouter(
      initialLocation: '/form',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('address book')),
          routes: [GoRoute(path: 'form', builder: (_, _) => AddressFormScreen(addressId: id))],
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(api)],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await _settle(tester);
  }

  Finder field(String label) => find.descendant(
        of: find.byWidgetPredicate((w) => w is FlorexField && w.label == label),
        matching: find.byType(TextFormField),
      );
  String text(WidgetTester tester, String label) => tester.widget<TextFormField>(field(label)).controller!.text;

  testWidgets('the fields are in the standard order, required but for landmark and label', (tester) async {
    await open(tester, _AddressApi());

    final fields = tester.widgetList<FlorexField>(find.byType(FlorexField)).toList();
    expect(fields.map((f) => f.label), [
      'Recipient name',
      'Mobile number',
      'Address',
      'Area / Locality',
      'City / Village',
      'Landmark (optional)',
      'District',
      'State',
      'PIN code',
      'Label (optional)',
    ]);
    expect(fields.where((f) => !f.isRequired).map((f) => f.label), ['Landmark (optional)', 'Label (optional)']);

    await tester.tap(find.text('SAVE ADDRESS'));
    await _settle(tester);
    expect(find.textContaining('Please enter your'), findsNWidgets(8));
  });

  testWidgets('the PIN fills a blank district and state, and all of it is sent', (tester) async {
    final api = _AddressApi();
    await open(tester, api);
    for (final MapEntry(:key, :value) in {
      'Recipient name': 'Asha Kulkarni',
      'Mobile number': '9822001100',
      'Address': 'Flat 4, MG Road',
      'Area / Locality': 'College Road',
      'City / Village': 'Ozar',
      'District': 'Dindori',
      'PIN code': '422001',
    }.entries) {
      await tester.enterText(field(key), value);
    }
    await _settle(tester);

    // What the customer typed stays; only the blank field is filled.
    expect(text(tester, 'District'), 'Dindori');
    expect(text(tester, 'State'), 'Maharashtra');

    await tester.tap(find.text('SAVE ADDRESS'));
    await _settle(tester);
    expect(api.sent, {
      'recipient_name': 'Asha Kulkarni',
      'recipient_phone': '9822001100',
      'full_address': 'Flat 4, MG Road',
      'area': 'College Road',
      'city': 'Ozar',
      'landmark': '',
      'district': 'Dindori',
      'state': 'Maharashtra',
      'pincode': '422001',
      'is_default': false,
    });
    expect(find.text('address book'), findsOneWidget);
    // Lets the "Address saved" message finish.
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('an address saved before the district opens with it filled in from the PIN', (tester) async {
    final old = <String, Object?>{...ScreenApi.address, 'city': null, 'district': null, 'state': null};
    await open(tester, _AddressApi(saved: old), id: 1);

    expect(text(tester, 'Address'), 'Flat 12, Shanti Residency');
    expect(text(tester, 'District'), 'Nashik');
    expect(Address.fromJson(old).lines, ['Flat 12, Shanti Residency', 'Gangapur Road', 'Near the college', '422013']);
  });

  testWidgets('a message from the server is shown on its own field', (tester) async {
    const message = 'FLOREX does not deliver to this PIN code yet.';
    await open(
      tester,
      _AddressApi(refusal: const ValidationFailure('Please check the form.', fieldErrors: {'pincode': [message]})),
      id: 1,
    );
    await tester.tap(find.text('UPDATE ADDRESS'));
    await _settle(tester);

    expect(find.descendant(of: field('PIN code'), matching: find.text(message)), findsOneWidget);
  });
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}
