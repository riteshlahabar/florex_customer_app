import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/florex_field.dart';
import '../../../../core/presentation/widgets/panels.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../addresses/domain/address.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../app/presentation/router/navigation.dart';
import '../checkout_draft.dart';
import 'checkout_card.dart';

/// "01 · Customer information": the address already chosen, not re-typed.
///
/// The earlier step collected it and the server has it saved, so repeating
/// the form here would only invite two versions of the same address.
class CustomerInformationSection extends StatelessWidget {
  const CustomerInformationSection({required this.address, super.key});

  final Address address;

  @override
  Widget build(BuildContext context) => CheckoutCard(
        title: '01 · Customer information',
        trailing: _ChangeLink(onTap: () => context.goTo(Routes.checkoutAddress)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Line(icon: Icons.person_outline, text: address.recipientName),
            _Line(icon: Icons.phone_outlined, text: address.recipientPhone),
            _Line(
              icon: Icons.location_on_outlined,
              text: [
                address.fullAddress,
                if (address.landmark case final String landmark) landmark,
                '${address.area}, Nashik, Maharashtra – ${address.pincode}',
              ].join('\n'),
            ),
          ],
        ),
      );
}

/// "02 · Delivery schedule": the chosen date and slot, plus any note for the
/// florist or the recipient.
class DeliveryScheduleSection extends StatelessWidget {
  const DeliveryScheduleSection({
    required this.draft,
    required this.instructions,
    super.key,
  });

  final CheckoutDraft draft;
  final TextEditingController instructions;

  @override
  Widget build(BuildContext context) => CheckoutCard(
        title: '02 · Delivery schedule',
        trailing: _ChangeLink(onTap: () => context.goTo(Routes.checkoutSchedule)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TintedPanel(
              color: const Color(0xFFFFF7FA),
              borderColor: const Color(0xFFF0DCE7),
              padding: const EdgeInsets.fromLTRB(15, 14, 15, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Line(
                    icon: Icons.event_outlined,
                    text: draft.date?.display ?? 'Select a delivery date',
                    isStrong: true,
                  ),
                  _Line(
                    icon: Icons.schedule_outlined,
                    text: draft.slot?.label ?? 'Select a delivery time slot',
                    isStrong: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 11),
            Text(
              'Advance booking only. Same-day or instant delivery is not available, '
              'and delivery is limited to configured Nashik PIN codes.',
              style: AppText.micro,
            ),
            const SizedBox(height: 14),
            FlorexField(
              label: 'Special instructions (optional)',
              controller: instructions,
              hint: 'Delivery notes or a message for the recipient',
              maxLines: 3,
            ),
          ],
        ),
      );
}

class _ChangeLink extends StatelessWidget {
  const _ChangeLink({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: onTap,
        child: Text(
          'CHANGE',
          style: AppText.nano.copyWith(color: AppColors.plum, letterSpacing: 0.6),
        ),
      );
}

class _Line extends StatelessWidget {
  const _Line({required this.icon, required this.text, this.isStrong = false});

  final IconData icon;
  final String text;
  final bool isStrong;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 13, color: AppColors.berry),
            const SizedBox(width: AppDimens.gapSm),
            Expanded(
              child: Text(
                text,
                style: isStrong
                    ? AppText.caption.copyWith(
                        color: AppColors.plum,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      )
                    : AppText.caption,
              ),
            ),
          ],
        ),
      );
}
