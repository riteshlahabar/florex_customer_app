import 'package:flutter/widgets.dart';

import '../domain/business_details.dart';
import '../domain/user.dart';

/// What is typed in the business fields, for the screen that holds the form.
class BusinessDetailsController {
  final type = ValueNotifier<CustomerType?>(null);
  final businessName = TextEditingController();
  final gstin = TextEditingController();

  /// Null until a type is chosen, which the form insists on.
  BusinessDetails? get value => switch (type.value) {
    final CustomerType chosen => BusinessDetails(type: chosen, businessName: businessName.text, gstin: gstin.text),
    null => null,
  };

  void fill(User user) {
    type.value = user.customerType;
    businessName.text = user.businessName ?? '';
    gstin.text = user.gstin ?? '';
  }

  void dispose() {
    type.dispose();
    businessName.dispose();
    gstin.dispose();
  }
}
