import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';

class SaleDisplay {
  SaleDisplay._();

  static const paymentStatuses = ['paid', 'partial', 'pending'];

  static String paymentStatusLabel(String status) {
    switch (status) {
      case 'paid':
        return AppStrings.paymentStatusPaid;
      case 'partial':
        return AppStrings.paymentStatusPartial;
      default:
        return AppStrings.paymentStatusPending;
    }
  }

  static Color paymentStatusColor(String status) {
    switch (status) {
      case 'paid':
        return AppColors.primaryGreen;
      case 'partial':
        return AppColors.warningOrange;
      default:
        return AppColors.expenseRed;
    }
  }

  static String shiftLabel(String shift) {
    switch (shift) {
      case 'afternoon':
        return AppStrings.afternoon;
      case 'evening':
        return AppStrings.evening;
      default:
        return AppStrings.morning;
    }
  }
}
