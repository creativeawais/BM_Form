import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';

// Urdu labels/colors for payment_method and payment_status enum values,
// kept out of the domain layer (same convention as AnimalStatusDisplay).
class SupplierDisplay {
  SupplierDisplay._();

  static const paymentMethods = ['cash', 'bank', 'easypaisa', 'jazzcash', 'other'];

  static String paymentMethodLabel(String? method) {
    switch (method) {
      case 'cash':
        return AppStrings.paymentMethodCash;
      case 'bank':
        return AppStrings.paymentMethodBank;
      case 'easypaisa':
        return AppStrings.paymentMethodEasypaisa;
      case 'jazzcash':
        return AppStrings.paymentMethodJazzcash;
      case 'other':
        return AppStrings.paymentMethodOther;
      default:
        return AppStrings.notProvided;
    }
  }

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
}
