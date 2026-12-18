import 'package:customer_florex_app/core/types/address_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('an address reads in the standard order', () {
    expect(
      addressLines(
        pincode: '422013',
        state: 'Maharashtra',
        district: 'Nashik',
        landmark: 'Near the temple',
        city: 'Adgaon',
        area: 'Gangapur Road',
        fullAddress: 'Flat 12, MG Road',
      ),
      ['Flat 12, MG Road', 'Gangapur Road, Adgaon', 'Near the temple', 'Dist. Nashik, Maharashtra – 422013'],
    );
  });

  test('empty parts are skipped, so an old address reads normally', () {
    expect(addressLines(fullAddress: 'Flat 12', area: 'Camp', landmark: ' ', pincode: '422001'), [
      'Flat 12',
      'Camp',
      '422001',
    ]);
    expect(addressLines(), isEmpty);
  });
}
