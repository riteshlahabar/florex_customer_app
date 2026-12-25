import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/panels.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../app/presentation/router/navigation.dart';
import '../../domain/approval_status.dart';
import '../approval_look.dart';

/// The account's approval status in one line, leading to its own screen.
class ApprovalStatusCard extends StatelessWidget {
  const ApprovalStatusCard({required this.status, super.key});

  final ApprovalStatus status;

  @override
  Widget build(BuildContext context) => FlorexCard(
        onTap: () => context.goTo(Routes.approval),
        child: Row(
          children: [
            Icon(status.icon, size: 22, color: status.color),
            const SizedBox(width: AppDimens.gapMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Account status', style: AppText.micro),
                  const SizedBox(height: 2),
                  Text(status.title, style: AppText.label.copyWith(color: status.color)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, size: 20, color: AppColors.muted),
          ],
        ),
      );
}
