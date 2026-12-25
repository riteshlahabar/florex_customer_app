import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Stands in for Razorpay's native window: the real plugin talks to it over
/// its own channel, so only the native part is faked.
class RazorpayChannel {
  RazorpayChannel() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_channel, _answer);
  }

  static const _channel = MethodChannel('razorpay_flutter');

  /// What the window answers when it closes; it may throw as a broken plugin does.
  FutureOr<Object?> Function() onOpen = () => paid();

  /// An answer the native side kept from an earlier run of the app.
  Object? kept;

  /// The options of every window opened.
  final List<Map<Object?, Object?>> opened = [];

  Future<Object?> _answer(MethodCall call) async {
    if (call.method == 'resync') {
      final answer = kept;
      kept = null;
      return answer;
    }
    opened.add(call.arguments as Map<Object?, Object?>);
    return onOpen();
  }

  /// Without the native side every call fails, as on an unsupported phone.
  static void remove() =>
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_channel, null);

  static Map<String, Object?> paid({String? signature = 'signed'}) => {
        'type': 0,
        'data': {
          'razorpay_payment_id': 'pay_abc',
          'razorpay_order_id': 'order_abc',
          'razorpay_signature': signature,
        },
      };

  /// [code] as the plugin translates it: 0 network, 1 options, 2 cancelled, 100 other.
  static Map<String, Object?> failed(int code, [String? message]) => {
        'type': 1,
        'data': {'code': code, 'message': message},
      };

  static Map<String, Object?> wallet(String name) => {
        'type': 2,
        'data': {'external_wallet': name},
      };
}
