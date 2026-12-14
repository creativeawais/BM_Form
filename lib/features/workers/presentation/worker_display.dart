import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';

class WorkerDisplay {
  WorkerDisplay._();

  static const paymentTypes = ['salary', 'advance', 'bonus', 'deduction'];

  static String paymentTypeLabel(String type) {
    switch (type) {
      case 'salary':
        return AppStrings.paymentTypeSalary;
      case 'advance':
        return AppStrings.paymentTypeAdvance;
      case 'bonus':
        return AppStrings.paymentTypeBonus;
      case 'deduction':
        return AppStrings.paymentTypeDeduction;
      default:
        return type;
    }
  }

  static Color paymentTypeColor(String type) {
    switch (type) {
      case 'salary':
        return AppColors.primaryGreen;
      case 'advance':
        return AppColors.warningOrange;
      case 'bonus':
        return AppColors.milkBlue;
      case 'deduction':
        return AppColors.expenseRed;
      default:
        return AppColors.textSecondary;
    }
  }
}
