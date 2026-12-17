import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/panels.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../app/presentation/router/navigation.dart';
import '../../domain/user.dart';

/// The "welcome back" card: an initial, the customer's name, their contact
/// details and the way to edit them.
class ProfileHero extends StatelessWidget {
  const ProfileHero({required this.user, super.key});

  final User user;

  /// The customer's identity line: the email is the account, the phone is an
  /// optional delivery contact.
  String get _contact => [user.email, ?user.phone].join(' · ');

  @override
  Widget build(BuildContext context) => FlorexCard(
    padding: EdgeInsets.zero,
    radius: 14,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(AppDimens.gapLg),
          child: Row(
            children: [
              _Avatar(name: user.name),
              const SizedBox(width: AppDimens.gapMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('WELCOME BACK', style: AppText.nano.copyWith(letterSpacing: 1.2)),
                    const SizedBox(height: 4),
                    Text(
                      user.displayName,
                      style: AppText.h4.copyWith(fontSize: 19),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _contact.isEmpty ? 'Add your details' : _contact,
                      style: AppText.micro,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => context.goTo(Routes.profile),
                icon: const Icon(Icons.edit_outlined, size: 17),
                tooltip: 'Edit profile',
                color: AppColors.plum,
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(AppDimens.gapLg, 11, 11, 11),
          decoration: const BoxDecoration(
            color: AppColors.blushTint,
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(13)),
          ),
          child: Row(
            children: [
              Expanded(child: Text('Keep your account details up to date', style: AppText.micro)),
              TextButton(
                onPressed: () => context.goTo(Routes.profile),
                // An arrow as an Icon, not a character: the glyph falls
                // back to the emoji font on Android and turns blue.
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('EDIT PROFILE', style: AppText.nano.copyWith(color: AppColors.plum, letterSpacing: 0.6)),
                    const SizedBox(width: 4),
                    const Icon(Icons.north_east, size: 10, color: AppColors.plum),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name});

  final String? name;

  String get _initial {
    final trimmed = name?.trim() ?? '';
    return trimmed.isEmpty ? 'F' : trimmed.characters.first.toUpperCase();
  }

  @override
  Widget build(BuildContext context) => Container(
    width: 48,
    height: 48,
    alignment: Alignment.center,
    decoration: const BoxDecoration(color: AppColors.blush, shape: BoxShape.circle),
    child: Text(_initial, style: AppText.h4.copyWith(fontSize: 20, color: AppColors.plum)),
  );
}
