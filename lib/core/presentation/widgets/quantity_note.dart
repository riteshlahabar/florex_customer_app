import 'package:flutter/material.dart';

import '../../theme/app_text_styles.dart';
import '../../types/quantity_rule.dart';
import '../../types/sale_unit.dart';

/// "Minimum 10, then in steps of 5. 12 stems in each bunch." under a quantity,
/// on the product page and on a cart line. Nothing when neither applies.
class QuantityNote extends StatelessWidget {
  const QuantityNote({required this.rule, required this.unit, this.stemsPerPack, super.key});

  final QuantityRule rule;
  final SaleUnit unit;
  final int? stemsPerPack;

  @override
  Widget build(BuildContext context) {
    final note = [
      ?rule.describe(),
      if (stemsPerPack case final int stems when stems > 0)
        '$stems ${stems == 1 ? 'stem' : 'stems'} in each ${unit.label}.',
    ].join(' ');
    if (note.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(note, style: AppText.micro),
    );
  }
}
