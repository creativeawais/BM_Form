import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';

// Central label/color mapping for the animals.status and
// animals.health_status enums, so the list card, filter/sort sheets, form
// dropdowns, and profile badges never drift out of sync with each other.
class AnimalStatusDisplay {
  AnimalStatusDisplay._();

  static const List<String> statusValues = [
    'milking',
    'dry',
    'pregnant',
    'sick',
    'under_treatment',
    'sold',
    'dead',
  ];

  static const List<String> healthStatusValues = [
    'healthy',
    'sick',
    'under_treatment',
    'recovered',
  ];

  static String statusLabel(String status) {
    switch (status) {
      case 'milking':
        return AppStrings.statusMilking;
      case 'dry':
        return AppStrings.statusDry;
      case 'pregnant':
        return AppStrings.statusPregnant;
      case 'sick':
        return AppStrings.statusSick;
      case 'under_treatment':
        return AppStrings.statusUnderTreatment;
      case 'sold':
        return AppStrings.statusSold;
      case 'dead':
        return AppStrings.statusDead;
      default:
        return status;
    }
  }

  static Color statusColor(String status) {
    switch (status) {
      case 'milking':
        return AppColors.primaryGreen;
      case 'dry':
        return AppColors.textSecondary;
      case 'pregnant':
        return AppColors.medicinePurple;
      case 'sick':
        return AppColors.expenseRed;
      case 'under_treatment':
        return AppColors.warningOrange;
      case 'sold':
        return AppColors.milkBlue;
      case 'dead':
        return AppColors.textSecondary;
      default:
        return AppColors.textSecondary;
    }
  }

  static String healthStatusLabel(String healthStatus) {
    switch (healthStatus) {
      case 'healthy':
        return AppStrings.healthHealthy;
      case 'sick':
        return AppStrings.healthSick;
      case 'under_treatment':
        return AppStrings.healthUnderTreatment;
      case 'recovered':
        return AppStrings.healthRecovered;
      default:
        return healthStatus;
    }
  }

  static Color healthStatusColor(String healthStatus) {
    switch (healthStatus) {
      case 'healthy':
        return AppColors.primaryGreen;
      case 'sick':
        return AppColors.expenseRed;
      case 'under_treatment':
        return AppColors.warningOrange;
      case 'recovered':
        return AppColors.milkBlue;
      default:
        return AppColors.textSecondary;
    }
  }

  static String animalTypeLabel(String? animalType) {
    switch (animalType) {
      case 'cow':
        return AppStrings.animalTypeCow;
      case 'buffalo':
        return AppStrings.animalTypeBuffalo;
      case 'goat':
        return AppStrings.animalTypeGoat;
      case 'sheep':
        return AppStrings.animalTypeSheep;
      case 'other':
        return AppStrings.animalTypeOther;
      default:
        return AppStrings.notProvided;
    }
  }

  static String genderLabel(String? gender) {
    switch (gender) {
      case 'male':
        return AppStrings.genderMale;
      case 'female':
        return AppStrings.genderFemale;
      default:
        return AppStrings.notProvided;
    }
  }
}
