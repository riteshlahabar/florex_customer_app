import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/order.dart';

/// The order's status timeline: a numbered rail with the server's own labels.
///
/// Only the entries the server reports are drawn - no invented future steps,
/// because which states an order will pass through is the server's business.
class OrderTimeline extends StatelessWidget {
  const OrderTimeline({required this.entries, super.key});

  final List<TrackingEntry> entries;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return Text(
        'No status updates yet. FLOREX will update this as your order moves.',
        style: AppText.caption,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < entries.length; i++)
          _Step(
            index: i + 1,
            entry: entries[i],
            isLast: i == entries.length - 1,
          ),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.index, required this.entry, required this.isLast});

  final int index;
  final TrackingEntry entry;
  final bool isLast;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.plum,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$index',
                  style: AppText.nano.copyWith(color: AppColors.card, letterSpacing: 0),
                ),
              ),
              if (!isLast)
                Container(
                  width: 1,
                  height: 42,
                  color: AppColors.lineWarm,
                ),
            ],
          ),
          const SizedBox(width: AppDimens.gapMd),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : AppDimens.gapLg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.statusLabel,
                    style: AppText.caption.copyWith(
                      color: AppColors.plum,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (entry.at case final at?)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(at.display, style: AppText.micro.copyWith(fontSize: 9)),
                    ),
                  if (entry.note case final String note)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(note, style: AppText.micro),
                    ),
                ],
              ),
            ),
          ),
        ],
      );
}
