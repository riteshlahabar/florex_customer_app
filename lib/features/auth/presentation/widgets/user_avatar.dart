import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

/// The customer's photo in a circle, or their initials when there is none
/// (or it fails to load).
class UserAvatar extends StatelessWidget {
  const UserAvatar({required this.name, this.url, this.size = 48, super.key});

  final String? name;
  final String? url;
  final double size;

  /// Up to two initials from the name; "F" for FLOREX when there is no name.
  String get initials {
    final words = (name ?? '').trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return 'F';
    final first = words.first.characters.first;
    final last = words.length > 1 ? words.last.characters.first : '';
    return '$first$last'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final fallback = Center(
      child: Text(
        initials,
        style: AppText.h4.copyWith(fontSize: size * 0.36, color: AppColors.plum, height: 1),
      ),
    );
    final source = url;

    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.blush,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.card, width: size > 60 ? 3 : 2),
        boxShadow: const [BoxShadow(color: AppColors.shadowCard, blurRadius: 12, offset: Offset(0, 4))],
      ),
      child: source == null || source.isEmpty
          ? fallback
          : Image.network(
              source,
              fit: BoxFit.cover,
              semanticLabel: 'Profile photo',
              errorBuilder: (_, _, _) => fallback,
            ),
    );
  }
}
