import 'package:customer_florex_app/features/app/presentation/router/app_routes.dart';
import 'package:customer_florex_app/features/auth/domain/approval_status.dart';
import 'package:customer_florex_app/features/auth/presentation/session_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app_harness.dart';
import '../../support/fixtures.dart';
import '../../support/screen_api.dart';

/// "Account status": what each status says and what the customer can do.
void main() {
  Future<AppHarness> open(WidgetTester tester, String status, {String? note}) =>
      AppHarness.open(tester, Routes.approval, api: ScreenApi()..me = closedUserJson(status, note: note));

  const buttons = {
    'pending': 'CHECK AGAIN',
    'info_requested': 'UPDATE MY DETAILS',
    'approved': 'START SHOPPING',
    'rejected': 'CONTACT FLOREX',
    'suspended': 'CONTACT FLOREX',
  };

  for (final MapEntry(key: status, value: button) in buttons.entries) {
    testWidgets('$status shows its title, the server\'s message and "$button"', (tester) async {
      await open(tester, status);

      expect(find.text(ApprovalStatus.fromApi(status).title), findsOneWidget);
      expect(find.text('Server message for $status.'), findsOneWidget);
      expect(find.text(button), findsOneWidget);
    });
  }

  testWidgets('what FLOREX asked for is shown and leads to the profile', (tester) async {
    final app = await open(tester, 'info_requested', note: 'Please send your GSTIN.');
    expect(find.text('What FLOREX needs'), findsOneWidget);
    expect(find.text('Please send your GSTIN.'), findsOneWidget);

    await tester.tap(find.text('UPDATE MY DETAILS'));
    await AppHarness.settle(tester);

    expect(app.location, Routes.profile);
  });

  testWidgets('checking again notices the approval', (tester) async {
    final api = ScreenApi()..me = closedUserJson('pending');
    final app = await AppHarness.open(tester, Routes.approval, api: api);

    api.me = userJson();
    await tester.tap(find.text('CHECK AGAIN'));
    await AppHarness.settle(tester);

    expect(find.text('Account approved'), findsOneWidget);
    expect(app.container.read(sessionViewModelProvider).value?.approvalStatus, ApprovalStatus.approved);
  });

  testWidgets('a guest is sent to sign-in', (tester) async {
    final app = await AppHarness.open(tester, Routes.approval, signedIn: false);

    expect(app.location, Routes.signIn);
  });
}
