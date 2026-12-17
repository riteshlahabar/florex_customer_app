import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_dimens.dart';

/// Holds page content to the 430px width the design is drawn at.
///
/// On a phone this is a no-op. On a tablet or a desktop window the content
/// stays phone-width and centred on [AppColors.shell] instead of stretching a
/// layout that was never designed to be wide.
class PhoneFrame extends StatelessWidget {
  const PhoneFrame({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width > AppDimens.phoneWidth;
    return ColoredBox(
      color: isWide ? AppColors.shell : AppColors.paper,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppDimens.phoneWidth),
          child: ColoredBox(color: AppColors.paper, child: child),
        ),
      ),
    );
  }
}
