import 'package:customer_florex_app/core/types/mobile_number.dart';
import 'package:customer_florex_app/features/auth/domain/approval_status.dart';
import 'package:customer_florex_app/features/auth/domain/business_details.dart';
import 'package:customer_florex_app/features/auth/domain/customer_fields.dart';
import 'package:customer_florex_app/features/auth/domain/price_access.dart';
import 'package:customer_florex_app/features/auth/domain/user.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fixtures.dart';

void main() {
  test('every spelling of a mobile number is the same 10 digits', () {
    for (final typed in ['9876543210', '+91 98765 43210', '098765-43210', '919876543210']) {
      expect(MobileNumber.normalise(typed), '9876543210', reason: typed);
      expect(MobileNumber.isValid(typed), isTrue, reason: typed);
    }
    for (final typed in ['', '98765', '5876543210', '98765432101', 'asha@example.com']) {
      expect(MobileNumber.isValid(typed), isFalse, reason: typed);
    }
    expect(MobileNumber.display('9876543210'), '+91 98765 43210');
  });

  test('a GSTIN is checked as the server checks it', () {
    expect(BusinessDetails.isGstin('27ABCDE1234F1Z5'), isTrue);
    expect(BusinessDetails.isGstin('27abcde1234f1z5'), isTrue);
    for (final wrong in ['27ABCDE1234F1Z', '27ABCDE1234F0Z5', 'ABCDE1234F1Z527']) {
      expect(BusinessDetails.isGstin(wrong), isFalse, reason: wrong);
    }
  });

  test('an empty GSTIN is not sent', () {
    const details = BusinessDetails(type: CustomerType.business, businessName: ' Asha Flowers ', gstin: ' ');

    expect(details.toJson(), {'customer_type': 'business', 'business_name': 'Asha Flowers'});
  });

  test('an email is only checked loosely: the server decides', () {
    expect(CustomerFields.emailError('asha@shop.co.in'), isNull);
    expect(CustomerFields.emailError('asha@shop'), isNotNull);
    expect(CustomerFields.emailError('not-an-address'), isNotNull);
  });

  test('the customer carries what the server says about the account', () {
    final user = User.fromJson({
      ...closedUserJson('info_requested', note: 'Send your GSTIN.'),
      'customer_type': 'business',
      'business_name': 'Asha Flowers',
      'gstin': '27ABCDE1234F1Z5',
    });

    expect(user.approvalStatus, ApprovalStatus.infoRequested);
    expect(user.approvalNote, 'Send your GSTIN.');
    expect(user.customerType, CustomerType.business);
    expect(user.canEditBusinessDetails, isTrue);
  });

  test('prices open for an approved customer only', () {
    bool isOpen(Object? status) =>
        PriceAccess.of(User.fromJson({...userJson(), 'approval_status': status})).isOpen;

    expect(isOpen('approved'), isTrue);
    for (final closed in ['pending', 'info_requested', 'rejected', 'suspended', 'something_new', null]) {
      expect(isOpen(closed), isFalse, reason: '$closed');
    }
    expect(const PriceAccess.guest().isOpen, isFalse);
    expect(const PriceAccess.checking().isOpen, isFalse);
  });
}
