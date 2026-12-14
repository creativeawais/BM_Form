import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/quick_action_button.dart';

class _ReportCard {
  const _ReportCard({required this.icon, required this.color, required this.label, required this.path});
  final IconData icon;
  final Color color;
  final String label;
  final String path;
}

class ReportsHubScreen extends StatelessWidget {
  const ReportsHubScreen({super.key});

  static final _cards = [
    const _ReportCard(
      icon: Icons.water_drop_outlined,
      color: AppColors.milkBlue,
      label: AppStrings.milkProducedGeneric,
      path: '/reports/milk-production',
    ),
    const _ReportCard(
      icon: Icons.point_of_sale_outlined,
      color: AppColors.milkBlue,
      label: AppStrings.milkSales,
      path: '/reports/milk-sales',
    ),
    const _ReportCard(
      icon: Icons.people_alt_outlined,
      color: AppColors.primaryDarkGreen,
      label: AppStrings.customers,
      path: '/customers',
    ),
    const _ReportCard(
      icon: Icons.receipt_long_outlined,
      color: AppColors.expenseRed,
      label: AppStrings.expenses,
      path: '/reports/expenses',
    ),
    const _ReportCard(
      icon: Icons.trending_up_rounded,
      color: AppColors.primaryGreen,
      label: AppStrings.reportAnimalProfit,
      path: '/reports/animal-profitability',
    ),
    const _ReportCard(
      icon: Icons.healing_outlined,
      color: AppColors.medicinePurple,
      label: AppStrings.treatment,
      path: '/treatments',
    ),
    const _ReportCard(
      icon: Icons.vaccines_outlined,
      color: AppColors.medicinePurple,
      label: AppStrings.vaccination,
      path: '/vaccinations',
    ),
    const _ReportCard(
      icon: Icons.medication_outlined,
      color: AppColors.medicinePurple,
      label: AppStrings.medicines,
      path: '/medicines',
    ),
    const _ReportCard(
      icon: Icons.grass_outlined,
      color: AppColors.warningOrange,
      label: AppStrings.fodderAndFeed,
      path: '/feed',
    ),
    const _ReportCard(
      icon: Icons.local_shipping_outlined,
      color: AppColors.primaryDarkGreen,
      label: AppStrings.suppliersTitle,
      path: '/suppliers',
    ),
    const _ReportCard(
      icon: Icons.engineering_outlined,
      color: AppColors.primaryDarkGreen,
      label: AppStrings.workersTitle,
      path: '/workers',
    ),
    const _ReportCard(
      icon: Icons.account_balance_outlined,
      color: AppColors.primaryDarkGreen,
      label: AppStrings.profitAndLoss,
      path: '/reports/profit-loss',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          mainAxisExtent: 132,
        ),
        itemCount: _cards.length,
        itemBuilder: (context, index) {
          final card = _cards[index];
          return QuickActionButton(
            icon: card.icon,
            color: card.color,
            label: card.label,
            onTap: () => context.push(card.path),
          );
        },
      ),
    );
  }
}
