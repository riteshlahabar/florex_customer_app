import '../../../core/network/api_client.dart';
import '../domain/order.dart';
import '../domain/payment_gateway.dart';
import '../domain/payment_repository.dart';
import 'order_number.dart';

class PaymentRepositoryImpl implements PaymentRepository {
  PaymentRepositoryImpl(this._api);

  final ApiClient _api;

  @override
  Future<Order> payNow(String orderNumber) async =>
      Order.fromJson((await _api.post('/orders/${checkedOrderNumber(orderNumber)}/pay')).object);

  @override
  Future<Order> verify(PaymentReceipt receipt) async => Order.fromJson(
        (await _api.post('/payments/verify', body: {
          'razorpay_order_id': receipt.razorpayOrderId,
          'razorpay_payment_id': receipt.razorpayPaymentId,
          'razorpay_signature': receipt.razorpaySignature,
        }))
            .object,
      );

  @override
  Future<bool> isAwaitingPayment(String orderNumber) async {
    final status = (await _api.get('/payments/${checkedOrderNumber(orderNumber)}')).object;
    // Strict: a missing flag must not read as "no longer waiting", i.e. paid.
    final isAwaiting = status['is_awaiting_payment'];
    if (isAwaiting is bool) return isAwaiting;
    throw const FormatException('Expected "is_awaiting_payment" to be a boolean.');
  }
}
