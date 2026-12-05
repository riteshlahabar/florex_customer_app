import 'package:customer_florex_app/core/error/error_mapper.dart';
import 'package:customer_florex_app/core/error/failure.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_adapter.dart';

void main() {
  const mapper = ErrorMapper();

  Map<String, dynamic> error(String code, {Map<String, dynamic> extra = const {}}) =>
      {'error': {'code': code, 'message': 'Server says no.', ...extra}};

  test('validation errors keep their field messages', () {
    final failure = mapper.fromResponse(422, error('VALIDATION_FAILED', extra: {
      'errors': {'pincode': ['Enter a valid PIN.']},
    }), null);

    expect(failure, isA<ValidationFailure>());
    expect((failure as ValidationFailure).firstErrorFor('pincode'), 'Enter a valid PIN.');
  });

  test('business rules carry their stable code', () {
    final failure = mapper.fromResponse(422, error('SLOT_UNAVAILABLE'), null);

    expect(failure, isA<BusinessRuleFailure>());
    expect((failure as BusinessRuleFailure).code, 'SLOT_UNAVAILABLE');
    expect(failure.message, 'Server says no.');
  });

  test('PRICE_CHANGED carries both totals', () {
    final failure = mapper.fromResponse(409, error('PRICE_CHANGED', extra: {
      'expected_total': money(79500),
      'actual_total': money(84500),
    }), null);

    expect(failure, isA<PriceChangedFailure>());
    expect((failure as PriceChangedFailure).actual.paise, 84500);
    expect(failure.expected.paise, 79500);
  });

  test('server errors never expose the server message', () {
    expect(mapper.fromResponse(500, error('SERVER_ERROR'), null).message, isNot('Server says no.'));
  });

  test('status codes are a fallback when the body is not an envelope', () {
    expect(mapper.fromResponse(401, 'html', null), isA<UnauthenticatedFailure>());
    expect(mapper.fromResponse(503, null, null), isA<ServiceUnavailableFailure>());
  });

  test('timeouts and lost connections are network failures', () {
    final request = RequestOptions(path: '/x');
    expect(mapper.map(DioException(requestOptions: request, type: DioExceptionType.connectionTimeout)), isA<NetworkFailure>());
    expect(mapper.map(DioException(requestOptions: request, type: DioExceptionType.connectionError)), isA<NetworkFailure>());
  });

  test('a contract mismatch is unexpected, not a crash', () {
    expect(mapper.map(const FormatException('bad')), isA<UnexpectedFailure>());
  });
}
