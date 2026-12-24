import 'package:flutter_test/flutter_test.dart';

import '../../support/app_harness.dart';
import '../../support/screen_api.dart';
import '../../support/screen_api_orders.dart';

/// When an order can no longer be cancelled, the server's reason is shown in
/// place of the button - and nothing at all when the server gives none.
void main() {
  const reason = 'Cancellation closed 24 hours before the delivery day.';

  testWidgets('shows the server reason when cancelling is closed', (tester) async {
    await AppHarness.open(
      tester,
      '/orders/FX10248',
      api: ScreenApi(order: {
        'is_cancellable': false,
        'can_request_cancellation': false,
        'cancellation_closed_reason': reason,
      }),
    );

    expect(find.text(reason), findsOneWidget);
    expect(find.text('CANCEL THIS ORDER'), findsNothing);
  });

  testWidgets('shows nothing when cancelling is closed and no reason is sent', (tester) async {
    await AppHarness.open(
      tester,
      '/orders/FX10248',
      api: ScreenApi(order: {'is_cancellable': false, 'can_request_cancellation': false}),
    );

    expect(find.text(reason), findsNothing);
    expect(find.text('CANCEL THIS ORDER'), findsNothing);
    expect(find.text('REQUEST CANCELLATION'), findsNothing);
  });

  testWidgets('a cancellable order shows the button, not the reason', (tester) async {
    await AppHarness.open(
      tester,
      '/orders/FX10248',
      api: ScreenApi(order: {...paidOrder, 'cancellation_closed_reason': reason}),
    );

    expect(find.text('CANCEL THIS ORDER'), findsOneWidget);
    expect(find.text(reason), findsNothing);
  });
}
