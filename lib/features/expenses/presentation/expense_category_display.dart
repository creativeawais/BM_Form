import 'package:flutter/material.dart';

// Icons for the 14 seeded categories, keyed by name_key -- custom
// admin-added categories (no matching key) fall back to a generic icon.
class ExpenseCategoryDisplay {
  ExpenseCategoryDisplay._();

  static IconData iconFor(String nameKey) {
    switch (nameKey) {
      case 'animal_purchase':
        return Icons.pets_outlined;
      case 'cleaning':
        return Icons.cleaning_services_outlined;
      case 'doctor_fee':
        return Icons.medical_services_outlined;
      case 'electricity':
        return Icons.bolt_outlined;
      case 'farm_supplies':
        return Icons.inventory_2_outlined;
      case 'fodder':
      case 'wanda':
        return Icons.grass_outlined;
      case 'labor':
        return Icons.engineering_outlined;
      case 'medicine':
        return Icons.medication_outlined;
      case 'repair':
        return Icons.build_outlined;
      case 'transport':
        return Icons.local_shipping_outlined;
      case 'vaccine':
        return Icons.vaccines_outlined;
      case 'water':
        return Icons.water_drop_outlined;
      case 'other':
      default:
        return Icons.receipt_long_outlined;
    }
  }
}
