import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/presentation/widgets/async_view.dart';
import '../../../../core/presentation/widgets/checkout_hero.dart';
import '../../../../core/presentation/widgets/florex_app_bar.dart';
import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/presentation/widgets/panels.dart';
import '../../../../core/presentation/widgets/section_heading.dart';
import '../../../../core/presentation/widgets/step_indicator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../app/presentation/router/navigation.dart';
import '../../../orders/presentation/checkout_draft.dart';
import '../../domain/delivery_models.dart';
import '../delivery_providers.dart';
import '../widgets/delivery_calendar.dart';

/// Checkout step 3: the delivery date and time slot.
///
/// FLOREX is advance-booking only, so the server lists which future dates are
/// bookable and how much capacity each slot has left. This screen shows that
/// and nothing more - it never decides a date is valid on its own.
class DeliveryScheduleScreen extends ConsumerWidget {
  const DeliveryScheduleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dates = ref.watch(deliveryDatesProvider);
    final draft = ref.watch(checkoutDraftProvider);

    return Scaffold(
      appBar: const FlorexTitleBar(title: 'Delivery schedule', subtitle: 'Step 3 of 3'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 17, 16, 30),
        children: [
          const Breadcrumb(['Home', 'Cart', 'Address', 'Schedule']),
          const SizedBox(height: 15),
          const CheckoutHero(
            kicker: 'Plan your flower delivery',
            title: 'Choose Date & Time',
            titleSize: 26,
            intro: 'Select an eligible future date and an available delivery '
                'slot for your FLOREX order.',
          ),
          const StepIndicator(steps: ['Cart', 'Address', 'Schedule'], currentIndex: 2),
          _Section(
            title: 'Select delivery date',
            subtitle: 'Advance booking only. Same-day or instant delivery is not available.',
            child: AsyncView<List<DeliveryDate>>(
              value: dates,
              onRetry: () => ref.invalidate(deliveryDatesProvider),
              skeleton: const LoadingBlock(height: 180),
              builder: (context, list) => list.isEmpty
                  ? const EmptyBlock(
                      icon: Icons.event_busy_outlined,
                      title: 'No dates available',
                      message: 'There are no bookable delivery dates right now. '
                          'Please try again later.',
                    )
                  : DeliveryCalendar(
                      available: list,
                      selected: draft.date,
                      onSelect: ref.read(checkoutDraftProvider.notifier).setDate,
                    ),
            ),
          ),
          if (draft.date case final date?)
            _SlotSection(date: date, selectedSlot: draft.slot)
          else
            _Section(
              title: 'Choose a delivery time slot',
              subtitle: 'Pick a date first and the available windows will appear here.',
              child: const SizedBox.shrink(),
            ),
          const SizedBox(height: 14),
          _ScheduleSummary(draft: draft),
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'Continue to checkout',
            height: 46,
            onPressed: draft.hasSchedule ? () => context.goTo(Routes.checkoutPayment) : null,
          ),
          TextButton(
            onPressed: () => context.pop(),
            child: Text(
              '← BACK TO ADDRESS',
              style: AppText.micro.copyWith(color: AppColors.plum, fontWeight: FontWeight.w700),
            ),
          ),
          Text(
            'Delivery is limited to configured Nashik PIN codes. Slot capacity, '
            'booking cut-offs and product lead times are set by FLOREX.',
            style: AppText.micro.copyWith(fontSize: 8),
          ),
        ],
      ),
    );
  }

}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.subtitle, required this.child});

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 13),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFF0E4EA)),
          borderRadius: BorderRadius.circular(AppDimens.radiusSm),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: AppText.h4.copyWith(fontSize: 18)),
            const SizedBox(height: 7),
            Text(subtitle, style: AppText.micro),
            const SizedBox(height: 13),
            child,
          ],
        ),
      );
}

class _SlotSection extends ConsumerWidget {
  const _SlotSection({required this.date, required this.selectedSlot});

  final DeliveryDate date;
  final DeliverySlot? selectedSlot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final slots = ref.watch(deliverySlotsProvider(date.display));

    return _Section(
      title: 'Choose a delivery time slot',
      subtitle: 'Available windows on ${date.display}.',
      child: AsyncView<List<DeliverySlot>>(
        value: slots,
        onRetry: () => ref.invalidate(deliverySlotsProvider(date.display)),
        skeleton: const LoadingBlock(height: 90),
        builder: (context, list) => list.isEmpty
            ? const EmptyBlock(
                icon: Icons.schedule_outlined,
                title: 'No slots left',
                message: 'Every window on this date is full. Please choose another date.',
              )
            : GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                itemCount: list.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: AppDimens.gapSm,
                  mainAxisSpacing: AppDimens.gapSm,
                  mainAxisExtent: 62,
                ),
                itemBuilder: (_, i) => _SlotTile(
                  slot: list[i],
                  isSelected: list[i].id == selectedSlot?.id,
                  onTap: () => ref
                      .read(checkoutDraftProvider.notifier)
                      .setSchedule(date: date, slot: list[i]),
                ),
              ),
      ),
    );
  }
}

class _SlotTile extends StatelessWidget {
  const _SlotTile({required this.slot, required this.isSelected, required this.onTap});

  final DeliverySlot slot;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Opacity(
        opacity: slot.isAvailable ? 1 : 0.38,
        child: GestureDetector(
          onTap: slot.isAvailable ? onTap : null,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xFFFFF8FB) : AppColors.card,
              border: Border.all(
                color: isSelected ? AppColors.plum : const Color(0xFFF0E4EA),
                width: isSelected ? 1.5 : 1,
              ),
              borderRadius: BorderRadius.circular(AppDimens.radiusSm),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  slot.label,
                  textAlign: TextAlign.center,
                  style: AppText.caption.copyWith(
                    color: AppColors.plum,
                    fontWeight: FontWeight.w700,
                    decoration: slot.isAvailable ? null : TextDecoration.lineThrough,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  slot.isAvailable ? '${slot.remaining} left' : 'Full',
                  style: AppText.micro.copyWith(fontSize: 8),
                ),
              ],
            ),
          ),
        ),
      );
}

class _ScheduleSummary extends StatelessWidget {
  const _ScheduleSummary({required this.draft});

  final CheckoutDraft draft;

  @override
  Widget build(BuildContext context) => TintedPanel(
        color: const Color(0xFFFAF6F8),
        borderColor: const Color(0xFFF0E4EA),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'YOUR DELIVERY SCHEDULE',
              style: AppText.nano.copyWith(color: AppColors.plum, letterSpacing: 0.9),
            ),
            const SizedBox(height: 6),
            Text(
              draft.hasSchedule
                  ? '${draft.date!.display} · ${draft.slot!.label}'
                  : 'Please select a delivery date and time slot.',
              style: AppText.micro.copyWith(color: const Color(0xFF817580)),
            ),
          ],
        ),
      );
}
