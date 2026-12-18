import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../checkout_flow_step.dart';

/// "1 Cart — 2 Address — 3 Schedule — 4 Payment": where the customer is in checkout.
class StepIndicator extends StatelessWidget {
  const StepIndicator({required this.steps, required this.currentIndex, super.key});

  /// The checkout flow from [CheckoutFlowStep], with [current] lit.
  StepIndicator.checkout(CheckoutFlowStep current, {Key? key})
      : this(
          steps: [for (final step in CheckoutFlowStep.values) step.label],
          currentIndex: current.index,
          key: key,
        );

  final List<String> steps;
  final int currentIndex;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 19),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < steps.length; i++) ...[
              if (i > 0)
                Flexible(
                  child: Container(
                    width: 25,
                    height: 1,
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    color: const Color(0xFFE9DCE4),
                  ),
                ),
              _Step(index: i, label: steps[i], isActive: i <= currentIndex),
            ],
          ],
        ),
      );
}

class _Step extends StatelessWidget {
  const _Step({required this.index, required this.label, required this.isActive});

  final int index;
  final String label;
  final bool isActive;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isActive ? AppColors.plum : const Color(0xFFF1E8ED),
              shape: BoxShape.circle,
            ),
            child: Text(
              '${index + 1}',
              style: AppText.nano.copyWith(
                color: isActive ? AppColors.card : const Color(0xFF8F7C87),
                letterSpacing: 0,
              ),
            ),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppText.nano.copyWith(
              color: isActive ? AppColors.plum : const Color(0xFFA89AA2),
              letterSpacing: 0,
            ),
          ),
        ],
      );
}
