import 'package:customer_florex_app/core/error/error_code.dart';
import 'package:customer_florex_app/core/error/failure.dart';
import 'package:customer_florex_app/core/network/dio_api_client.dart';
import 'package:customer_florex_app/core/network/token_refresher.dart';
import 'package:customer_florex_app/core/storage/cart_token_store.dart';
import 'package:customer_florex_app/core/storage/session_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_adapter.dart';
import '../support/test_dio.dart';

class CountingRefresher implements TokenRefresher {
  CountingRefresher(this.sessions, {this.succeed = true});

  final SessionStore sessions;
  final bool succeed;
  int calls = 0;

  @override
  Future<bool> refresh() async {
    calls++;
    await Future<void>.delayed(const Duration(milliseconds: 10));
    if (succeed) await sessions.save(const StoredSession(token: 'new-token'));
    return succeed;
  }
}

void main() {
  test('parses the envelope and sends the app headers and bearer token', () async {
    final http = TestHttp({'GET /me': (_) => FakeReply(200, envelope({'id': 1}, {'x': 1}))});
    await http.sessions.save(const StoredSession(token: 'abc'));

    final response = await DioApiClient(http.dio).get('/me');

    expect(response.object['id'], 1);
    expect(response.meta['x'], 1);
    final sent = http.adapter.requests.single.headers;
    expect(sent['Authorization'], 'Bearer abc');
    expect(sent['X-App-Version'], '1.0.0');
    expect(sent['Accept'], 'application/json');
  });

  test('an error envelope becomes a typed failure', () async {
    final http = TestHttp({
      'POST /cart/coupon': (_) => const FakeReply(422, {'error': {'code': 'COUPON_INVALID', 'message': 'Expired.'}}),
    });

    expect(
      () => DioApiClient(http.dio).post('/cart/coupon', body: {'code': 'X'}),
      throwsA(isA<BusinessRuleFailure>().having((f) => f.code, 'code', 'COUPON_INVALID')),
    );
  });

  test('an old guest cart token is sent on the merge only', () async {
    final token = 'A' * 40;
    final http = TestHttp({
      'GET /cart': (_) => FakeReply(200, envelope({})),
      'POST /cart/merge': (_) => FakeReply(200, envelope({})),
      'GET /products': (_) => FakeReply(200, envelope([])),
    });
    await http.store.write(SecureCartTokenStore.key, token);
    final api = DioApiClient(http.dio);

    await api.post('/cart/merge');
    await api.get('/cart');
    await api.get('/products');

    expect(http.adapter.requests.map((request) => request.headers['X-Cart-Token']), [token, null, null]);
  });

  test('a cart token in a response is not stored: there is no guest cart any more', () async {
    final http = TestHttp({
      'GET /cart': (_) => FakeReply(200, envelope({}), headers: {'X-Cart-Token': 'A' * 40}),
    });

    await DioApiClient(http.dio).get('/cart');

    expect(await http.cartTokens.read(), isNull);
  });

  const notApproved = FakeReply(403, {'error': {'code': 'APPROVAL_REQUIRED', 'message': 'Waiting for approval.'}});

  test('APPROVAL_REQUIRED is reported and still reaches the caller', () async {
    final http = TestHttp({
      'GET /cart': (_) => notApproved,
      'GET /orders/FX1': (_) => const FakeReply(403, {'error': {'code': 'FORBIDDEN', 'message': 'No.'}}),
    });
    var reported = 0;
    http.approval.stream.listen((_) => reported++);
    final api = DioApiClient(http.dio);

    await expectLater(
      api.get('/cart'),
      throwsA(isA<BusinessRuleFailure>().having((f) => f.code, 'code', ErrorCode.approvalRequired)),
    );
    await expectLater(api.get('/orders/FX1'), throwsA(isA<Failure>()));

    expect(reported, 1, reason: 'only an approval refusal is reported');
  });

  test('a call replayed after a refresh and then refused for approval is reported once', () async {
    final http = TestHttp(
      {
        'GET /cart': (request) => request.headers['Authorization'] == 'Bearer new-token'
            ? notApproved
            : const FakeReply(401, {'error': {'code': 'UNAUTHENTICATED', 'message': 'x'}}),
      },
      refresher: CountingRefresher.new,
    );
    await http.sessions.save(const StoredSession(token: 'old-token'));
    var reported = 0;
    http.approval.stream.listen((_) => reported++);

    await expectLater(DioApiClient(http.dio).get('/cart'), throwsA(isA<BusinessRuleFailure>()));
    await Future<void>.delayed(Duration.zero);

    expect(reported, 1);
  });

  FakeReply guarded(RequestOptions request) => request.headers['Authorization'] == 'Bearer new-token'
      ? FakeReply(200, envelope({'ok': true}))
      : const FakeReply(401, {'error': {'code': 'UNAUTHENTICATED', 'message': 'x'}});

  test('a 401 refreshes once for concurrent calls and replays them', () async {
    late CountingRefresher refresher;
    final http = TestHttp(
      {'GET /orders': guarded, 'GET /me': guarded},
      refresher: (sessions) => refresher = CountingRefresher(sessions),
    );
    await http.sessions.save(const StoredSession(token: 'old-token'));
    final api = DioApiClient(http.dio);

    final results = await Future.wait([api.get('/orders'), api.get('/me')]);

    expect(results.every((r) => r.object['ok'] == true), isTrue);
    expect(refresher.calls, 1);
    expect(http.adapter.requests, hasLength(4));
  });

  test('a failed refresh clears the session, signals expiry and does not loop', () async {
    late CountingRefresher refresher;
    final http = TestHttp(
      {'GET /orders': guarded},
      refresher: (sessions) => refresher = CountingRefresher(sessions, succeed: false),
    );
    await http.sessions.save(const StoredSession(token: 'old-token'));
    var expired = 0;
    http.expiry.stream.listen((_) => expired++);

    await expectLater(DioApiClient(http.dio).get('/orders'), throwsA(isA<UnauthenticatedFailure>()));
    await Future<void>.delayed(Duration.zero);

    expect(await http.sessions.read(), isNull);
    expect(expired, 1);
    expect(refresher.calls, 1);
    expect(http.adapter.requests, hasLength(1));
  });

  test('a 401 on the replayed call clears the session and signals expiry', () async {
    late CountingRefresher refresher;
    final http = TestHttp(
      {'GET /orders': (_) => const FakeReply(401, {'error': {'code': 'UNAUTHENTICATED', 'message': 'x'}})},
      refresher: (sessions) => refresher = CountingRefresher(sessions),
    );
    await http.sessions.save(const StoredSession(token: 'old-token'));
    var expired = 0;
    http.expiry.stream.listen((_) => expired++);

    await expectLater(DioApiClient(http.dio).get('/orders'), throwsA(isA<UnauthenticatedFailure>()));
    await Future<void>.delayed(Duration.zero);

    expect(await http.sessions.read(), isNull);
    expect(expired, 1);
    expect(refresher.calls, 1);
    expect(http.adapter.requests, hasLength(2));
  });

  test('the real refresher rotates the token through /auth/refresh', () async {
    final http = TestHttp({
      'POST /auth/refresh': (_) => FakeReply(200, envelope({'token': 'rotated', 'expires_at_iso': '2027-01-01T00:00:00+05:30'})),
      'GET /me': (request) => request.headers['Authorization'] == 'Bearer rotated'
          ? FakeReply(200, envelope({'id': 1}))
          : const FakeReply(401, {'error': {'code': 'UNAUTHENTICATED', 'message': 'x'}}),
    });
    await http.sessions.save(const StoredSession(token: 'old'));

    final response = await DioApiClient(http.dio).get('/me');

    expect(response.object['id'], 1);
    expect((await http.sessions.read())!.token, 'rotated');
  });
}
