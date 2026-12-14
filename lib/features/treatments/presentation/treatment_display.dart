import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';

class TreatmentDisplay {
  TreatmentDisplay._();

  static const recoveryStatuses = ['ongoing', 'improving', 'recovered', 'needs_recheck', 'critical'];

  static String recoveryStatusLabel(String status) {
    switch (status) {
      case 'ongoing':
        return AppStrings.recoveryOngoing;
      case 'improving':
        return AppStrings.recoveryImproving;
      case 'recovered':
        return AppStrings.recoveryRecovered;
      case 'needs_recheck':
        return AppStrings.recoveryNeedsRecheck;
      case 'critical':
        return AppStrings.recoveryCritical;
      default:
        return status;
    }
  }

  static Color recoveryStatusColor(String status) {
    switch (status) {
      case 'ongoing':
        return AppColors.warningOrange;
      case 'improving':
        return AppColors.milkBlue;
      case 'recovered':
        return AppColors.primaryGreen;
      case 'needs_recheck':
        return AppColors.medicinePurple;
      case 'critical':
        return AppColors.expenseRed;
      default:
        return AppColors.textSecondary;
    }
  }
}
