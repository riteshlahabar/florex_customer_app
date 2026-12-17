import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/delivery_models.dart';

/// The month grid for picking a delivery date.
///
/// Only the dates the server listed as bookable are tappable: lead times,
/// blackout dates and cut-offs are the server's rules, so the calendar shows
/// what it offered rather than deciding for itself. Months with no bookable
/// date cannot be reached.
class DeliveryCalendar extends StatefulWidget {
  const DeliveryCalendar({
    required this.available,
    required this.selected,
    required this.onSelect,
    super.key,
  });

  final List<DeliveryDate> available;
  final DeliveryDate? selected;
  final ValueChanged<DeliveryDate> onSelect;

  @override
  State<DeliveryCalendar> createState() => _DeliveryCalendarState();
}

class _DeliveryCalendarState extends State<DeliveryCalendar> {
  static const _monthNames = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];
  static const _weekdays = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];

  late DateTime _month;

  /// The bookable dates, keyed by `yyyy-mm-dd`.
  late Map<String, DeliveryDate> _byIso;

  @override
  void initState() {
    super.initState();
    _index();
    _month = _firstMonth();
  }

  @override
  void didUpdateWidget(DeliveryCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.available != oldWidget.available) {
      _index();
      _month = _firstMonth();
    }
  }

  void _index() => _byIso = {for (final date in widget.available) date.iso: date};

  DateTime _firstMonth() {
    final first = widget.available
        .map((d) => DateTime.tryParse(d.iso))
        .nonNulls
        .fold<DateTime?>(null, (a, b) => a == null || b.isBefore(a) ? b : a);
    final from = first ?? DateTime.now();
    return DateTime(from.year, from.month);
  }

  bool _monthHasDates(DateTime month) => _byIso.keys.any((iso) {
        final date = DateTime.tryParse(iso);
        return date != null && date.year == month.year && date.month == month.month;
      });

  void _step(int months) {
    final next = DateTime(_month.year, _month.month + months);
    if (_monthHasDates(next)) setState(() => _month = next);
  }

  static String _iso(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    // Monday-first, matching the weekday header.
    final leadingBlanks = DateTime(_month.year, _month.month).weekday - 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: AppDimens.gapSm, bottom: AppDimens.gapMd),
          child: Row(
            children: [
              _MonthButton(
                icon: Icons.chevron_left,
                tooltip: 'Previous month',
                onPressed: _monthHasDates(DateTime(_month.year, _month.month - 1))
                    ? () => _step(-1)
                    : null,
              ),
              Expanded(
                child: Text(
                  '${_monthNames[_month.month - 1]} ${_month.year}',
                  textAlign: TextAlign.center,
                  style: AppText.h5.copyWith(fontSize: 14),
                ),
              ),
              _MonthButton(
                icon: Icons.chevron_right,
                tooltip: 'Next month',
                onPressed: _monthHasDates(DateTime(_month.year, _month.month + 1))
                    ? () => _step(1)
                    : null,
              ),
            ],
          ),
        ),
        Row(
          children: [
            for (final day in _weekdays)
              Expanded(
                child: Text(
                  day,
                  textAlign: TextAlign.center,
                  style: AppText.nano.copyWith(fontSize: 7, letterSpacing: 0.5),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: leadingBlanks + daysInMonth,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisSpacing: 5,
            crossAxisSpacing: 5,
            mainAxisExtent: 48,
          ),
          itemBuilder: (_, index) {
            if (index < leadingBlanks) return const SizedBox.shrink();

            final day = index - leadingBlanks + 1;
            final date = DateTime(_month.year, _month.month, day);
            final bookable = _byIso[_iso(date)];

            return _DayCell(
              day: day,
              isBookable: bookable != null,
              isSelected: bookable != null && bookable == widget.selected,
              onTap: bookable == null ? null : () => widget.onSelect(bookable),
            );
          },
        ),
      ],
    );
  }
}

class _MonthButton extends StatelessWidget {
  const _MonthButton({required this.icon, required this.tooltip, this.onPressed});

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 28,
        height: 28,
        child: IconButton(
          onPressed: onPressed,
          tooltip: tooltip,
          padding: EdgeInsets.zero,
          iconSize: 16,
          color: AppColors.plum,
          disabledColor: AppColors.faint,
          style: IconButton.styleFrom(
            shape: RoundedRectangleBorder(
              side: const BorderSide(color: Color(0xFFF0E4EA)),
              borderRadius: BorderRadius.circular(AppDimens.radiusXs),
            ),
          ),
          icon: Icon(icon),
        ),
      );
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.isBookable,
    required this.isSelected,
    required this.onTap,
  });

  final int day;
  final bool isBookable;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Opacity(
        opacity: isBookable ? 1 : 0.3,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isSelected
                  ? AppColors.plum
                  : isBookable
                      ? AppColors.card
                      : const Color(0xFFFAF8F9),
              border: Border.all(color: isSelected ? AppColors.plum : const Color(0xFFF0E4EA)),
              borderRadius: BorderRadius.circular(AppDimens.radiusSm),
            ),
            child: Text(
              '$day',
              style: AppText.caption.copyWith(
                color: isSelected ? AppColors.card : const Color(0xFF655761),
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ),
      );
}
