import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

typedef FakeHandler = FakeReply Function(RequestOptions request);

class FakeReply {
  const FakeReply(this.status, this.body, {this.headers = const {}});

  final int status;
  final Object? body;
  final Map<String, String> headers;
}

/// A Dio adapter that answers from a route table, so tests run the real
/// interceptor chain without a network.
class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.routes);

  final Map<String, FakeHandler> routes;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requests.add(options);
    final handler = routes['${options.method} ${options.path}'];
    final reply = handler?.call(options) ?? const FakeReply(404, {'error': {'code': 'NOT_FOUND', 'message': 'nope'}});
    return ResponseBody.fromString(
      jsonEncode(reply.body),
      reply.status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
        for (final h in reply.headers.entries) h.key: [h.value],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> envelope(Object? data, [Map<String, dynamic>? meta]) => {'data': data, 'meta': ?meta};

Map<String, dynamic> money(int paise) => {'paise': paise, 'display': '₹${paise ~/ 100}'};
