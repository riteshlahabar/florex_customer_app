import 'package:dio/dio.dart';

import '../../error/error_code.dart';
import '../approval_signal.dart';

/// Raises [ApprovalRequiredSignal] when any call is refused with
/// `APPROVAL_REQUIRED`. The error itself still reaches the caller.
class ApprovalInterceptor extends Interceptor {
  ApprovalInterceptor(this._signal);

  final ApprovalRequiredSignal _signal;

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.response?.data case {'error': {'code': ErrorCode.approvalRequired}}) _signal.notify();
    handler.next(err);
  }
}
