import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../domain/approval_status.dart';

/// The icon and colour an approval status is shown with.
extension ApprovalLook on ApprovalStatus {
  IconData get icon => switch (this) {
        ApprovalStatus.pending => Icons.hourglass_empty,
        ApprovalStatus.infoRequested => Icons.edit_note,
        ApprovalStatus.approved => Icons.verified_outlined,
        ApprovalStatus.rejected => Icons.cancel_outlined,
        ApprovalStatus.suspended => Icons.pause_circle_outline,
      };

  Color get color => switch (this) {
        ApprovalStatus.pending || ApprovalStatus.infoRequested => AppColors.amberInk,
        ApprovalStatus.approved => AppColors.green,
        ApprovalStatus.rejected || ApprovalStatus.suspended => AppColors.danger,
      };
}
