import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/presentation/widgets/florex_field.dart';
import '../../../../core/theme/app_dimens.dart';

/// The two ends of a price range, typed in whole rupees and handed over in
/// paise. Either may be left empty.
class PriceRangeController {
  PriceRangeController({int? minPaise, int? maxPaise})
    : min = TextEditingController(text: _rupees(minPaise)),
      max = TextEditingController(text: _rupees(maxPaise));

  final TextEditingController min;
  final TextEditingController max;

  int? get minPaise => _paise(min.text);
  int? get maxPaise => _paise(max.text);

  /// What is wrong with the "to" price, or null.
  String? get maxError {
    final (from, to) = (minPaise, maxPaise);
    return from != null && to != null && to < from ? 'This must be more than the "from" price.' : null;
  }

  void dispose() {
    min.dispose();
    max.dispose();
  }

  static String _rupees(int? paise) => paise == null ? '' : '${paise ~/ 100}';

  /// Zero is no limit at all.
  static int? _paise(String text) {
    final rupees = int.tryParse(text.trim()) ?? 0;
    return rupees == 0 ? null : rupees * 100;
  }
}

/// "From" and "to", side by side. Only for a customer who may see prices.
class PriceRangeFields extends StatelessWidget {
  const PriceRangeFields({required this.controller, super.key});

  final PriceRangeController controller;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: _field('Price from (₹)', controller.min, TextInputAction.next)),
      const SizedBox(width: AppDimens.gapMd),
      Expanded(
        child: _field('Price to (₹)', controller.max, TextInputAction.done, validator: (_) => controller.maxError),
      ),
    ],
  );

  Widget _field(
    String label,
    TextEditingController controller,
    TextInputAction action, {
    String? Function(String value)? validator,
  }) => FlorexField(
    label: label,
    controller: controller,
    hint: 'Any',
    maxLength: 7,
    keyboardType: TextInputType.number,
    textInputAction: action,
    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
    validator: validator,
  );
}
