import 'package:customer_florex_app/core/presentation/widgets/florex_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The text box of the [FlorexField] labelled [label].
Finder fieldNamed(String label) => find.descendant(
      of: find.byWidgetPredicate((widget) => widget is FlorexField && widget.label == label),
      matching: find.byType(TextFormField),
    );
