import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/panels.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/user.dart';

/// The customer's details, read-only: the card the profile screen shows when
/// it is not being edited.
class ProfileDetailsCard extends StatelessWidget {
  const ProfileDetailsCard({required this.user, super.key});

  final User user;

  @override
  Widget build(BuildContext context) => FlorexCard(
    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
    child: Column(
      children: [
        ProfileDetailRow(icon: Icons.person_outline, label: 'FULL NAME', value: user.name),
        ProfileDetailRow(icon: Icons.mail_outline, label: 'EMAIL ADDRESS', value: user.email),
        ProfileDetailRow(icon: Icons.phone_outlined, label: 'MOBILE NUMBER', value: user.phone),
        if (user.joinedOn case final joined?)
          ProfileDetailRow(icon: Icons.event_outlined, label: 'CUSTOMER SINCE', value: joined.display),
      ],
    ),
  );
}

/// One labelled detail with its icon. "Not added" rather than a blank line,
/// so an empty optional field reads as a choice instead of a glitch.
class ProfileDetailRow extends StatelessWidget {
  const ProfileDetailRow({required this.icon, required this.label, required this.value, super.key});

  final IconData icon;
  final String label;
  final String? value;

  bool get _isEmpty => value == null || value!.isEmpty;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 11),
    child: Row(
      children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: AppColors.blushTint, borderRadius: BorderRadius.circular(9)),
          child: Icon(icon, size: 14, color: AppColors.plum),
        ),
        const SizedBox(width: AppDimens.gapMd),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppText.nano.copyWith(fontSize: 7, letterSpacing: 1)),
              const SizedBox(height: 3),
              Text(
                _isEmpty ? 'Not added' : value!,
                style: AppText.caption.copyWith(
                  color: _isEmpty ? AppColors.muted : AppColors.ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
