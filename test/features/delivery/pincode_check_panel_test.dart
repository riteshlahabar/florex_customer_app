import 'package:customer_florex_app/core/presentation/widgets/florex_field.dart';
import 'package:customer_florex_app/core/theme/app_dimens.dart';
import 'package:customer_florex_app/core/theme/app_theme.dart';
import 'package:customer_florex_app/features/delivery/presentation/widgets/pincode_check_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // The outline the customer sees, not the space reserved for the field.
  final outline = find.byWidgetPredicate((w) => w.runtimeType.toString() == '_BorderContainer');

  testWidgets('the PIN box is drawn as tall as the CHECK button', (tester) async {
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(theme: AppTheme.build(), home: const Scaffold(body: PincodeCheckPanel())),
    ));

    final button = tester.getSize(find.byType(FilledButton)).height;
    expect(tester.getSize(outline).height, button);
    expect(button, AppDimens.fieldHeight);
    expect(
      tester.getCenter(find.byType(EditableText)).dy,
      moreOrLessEquals(tester.getCenter(outline).dy, epsilon: 0.5),
    );

    await tester.enterText(find.byType(TextField), '42200199');
    expect(find.text('422001'), findsOneWidget);
  });

  testWidgets('a field with a length limit is as tall as one without', (tester) async {
    Future<double> height(int? maxLength) async {
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.build(),
        home: Scaffold(body: FlorexField(label: 'PIN', controller: TextEditingController(), maxLength: maxLength)),
      ));
      return tester.getSize(outline).height;
    }

    final limited = await height(6);
    final free = await height(null);
    expect(limited, free);
  });
}
