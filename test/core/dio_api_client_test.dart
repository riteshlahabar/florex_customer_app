import 'package:customer_florex_app/core/error/failure.dart';
import 'package:customer_florex_app/core/network/dio_api_client.dart';
import 'package:customer_florex_app/core/network/token_refresher.dart';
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

  test('a guest cart token is stored from the response and sent back on cart calls only', () async {
    final token = 'A' * 40;
    final http = TestHttp({
      'GET /cart': (_) => FakeReply(200, envelope({}), headers: {'X-Cart-Token': token}),
      'GET /products': (_) => FakeReply(200, envelope([])),
    });
    final api = DioApiClient(http.dio);

    await api.get('/cart');
    await api.get('/cart');
    await api.get('/products');

    expect(await http.cartTokens.read(), token);
    expect(http.adapter.requests[1].headers['X-Cart-Token'], token);
    expect(http.adapter.requests[2].headers.containsKey('X-Cart-Token'), isFalse);
  });

  test('a malformed cart token is not stored', () async {
    final http = TestHttp({'GET /cart': (_) => FakeReply(200, envelope({}), headers: {'X-Cart-Token': 'short'})});

    await DioApiClient(http.dio).get('/cart');

    expect(await http.cartTokens.read(), isNull);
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
