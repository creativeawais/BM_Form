import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/app_number_format.dart';
import '../../../core/widgets/error_state_view.dart';
import '../../../core/widgets/milk_production_chart.dart';
import '../../../core/widgets/quick_action_button.dart';
import '../../../core/widgets/section_heading.dart';
import '../../../core/widgets/summary_card.dart';
import '../../animals/domain/animal_filters.dart';
import '../../animals/presentation/providers/animal_providers.dart';
import '../../auth/presentation/providers/auth_providers.dart';
import '../../expenses/presentation/providers/expense_providers.dart';
import '../../expenses/presentation/widgets/add_expense_sheet.dart';
import '../../sales/presentation/providers/sales_providers.dart';
import '../../sales/presentation/widgets/add_sale_sheet.dart';
import '../domain/dashboard_summary.dart';
import '../domain/date_range.dart';
import 'providers/dashboard_providers.dart';
import 'widgets/dashboard_skeleton.dart';
import 'widgets/date_filter_bar.dart';
import 'widgets/welcome_header_card.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  void _goToAnimals(WidgetRef ref, BuildContext context, AnimalFilters filters) {
    ref.read(animalFiltersProvider.notifier).state = filters;
    context.go('/animals');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(dashboardSummaryProvider);
    final profileAsync = ref.watch(currentProfileProvider);
    final dateRange = ref.watch(dashboardDateRangeProvider);

    return RefreshIndicator(
      color: AppColors.primaryGreen,
      onRefresh: () async => ref.invalidate(dashboardSummaryProvider),
      child: summaryAsync.when(
        data: (summary) => _DashboardContent(
          summary: summary,
          fullName: profileAsync.valueOrNull?.fullName ?? '',
          dateRange: dateRange,
          onPresetSelected: (preset) {
            ref.read(dashboardDateRangeProvider.notifier).state =
                DashboardDateRange.forPreset(preset);
          },
          onCustomRangeSelected: (range) {
            ref.read(dashboardDateRangeProvider.notifier).state = range;
          },
          onAddAnimal: () => context.push('/animals/add'),
          onAddMilkEntry: () => context.push('/milk/add'),
          onAddExpense: () => showAddExpenseSheet(context),
          onViewExpenses: () {
            ref.read(expensesDateRangeProvider.notifier).state = dateRange;
            context.push('/expenses');
          },
          onAddSale: () => showAddSaleSheet(context),
          onViewSales: () {
            ref.read(salesDateRangeProvider.notifier).state = dateRange;
            context.go('/sales');
          },
          onAddTreatment: () => context.push('/treatments/add'),
          onAddMedicine: () => context.push('/medicines/add'),
          onViewAllAnimals: () => _goToAnimals(ref, context, const AnimalFilters()),
          onViewMilkingAnimals: () =>
              _goToAnimals(ref, context, const AnimalFilters(isMilking: true)),
          onViewSickAnimals: () =>
              _goToAnimals(
                ref,
                context,
                const AnimalFilters(healthStatuses: ['sick', 'under_treatment']),
              ),
        ),
        loading: () => const DashboardSkeleton(),
        error: (_, _) => ErrorStateView(
          onRetry: () => ref.invalidate(dashboardSummaryProvider),
        ),
      ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({
    required this.summary,
    required this.fullName,
    required this.dateRange,
    required this.onPresetSelected,
    required this.onCustomRangeSelected,
    required this.onAddAnimal,
    required this.onAddMilkEntry,
    required this.onViewAllAnimals,
    required this.onViewMilkingAnimals,
    required this.onViewSickAnimals,
    required this.onAddExpense,
    required this.onViewExpenses,
    required this.onAddSale,
    required this.onViewSales,
    required this.onAddTreatment,
    required this.onAddMedicine,
  });

  final DashboardSummary summary;
  final String fullName;
  final DashboardDateRange dateRange;
  final ValueChanged<DateRangePreset> onPresetSelected;
  final ValueChanged<DashboardDateRange> onCustomRangeSelected;
  final VoidCallback onAddAnimal;
  final VoidCallback onAddMilkEntry;
  final VoidCallback onViewAllAnimals;
  final VoidCallback onViewMilkingAnimals;
  final VoidCallback onViewSickAnimals;
  final VoidCallback onAddExpense;
  final VoidCallback onViewExpenses;
  final VoidCallback onAddSale;
  final VoidCallback onViewSales;
  final VoidCallback onAddTreatment;
  final VoidCallback onAddMedicine;

  Color _profitColor() =>
      summary.profit >= 0 ? AppColors.primaryGreen : AppColors.expenseRed;

  @override
  Widget build(BuildContext context) {
    final isToday = dateRange.isToday;
    final chartLabels = summary.chart
        .map((point) => DateFormat('EEE', 'ur').format(point.day))
        .toList();
    final chartValues = summary.chart.map((point) => point.qty).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        WelcomeHeaderCard(fullName: fullName),
        const SizedBox(height: 16),
        DateFilterBar(
          selected: dateRange,
          onPresetSelected: onPresetSelected,
          onCustomRangeSelected: onCustomRangeSelected,
        ),
        const SizedBox(height: 16),
        GridView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          // Fixed height per card (not an aspect ratio) -- Nastaliq labels
          // need guaranteed room regardless of screen width.
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            mainAxisExtent: 152,
          ),
          children: [
            SummaryCard(
              icon: Icons.water_drop_outlined,
              color: AppColors.milkBlue,
              label: isToday
                  ? AppStrings.milkProducedToday
                  : AppStrings.milkProducedGeneric,
              value: AppNumberFormat.quantity(summary.milkProduced),
            ),
            SummaryCard(
              icon: Icons.local_shipping_outlined,
              color: AppColors.milkBlue,
              label: isToday
                  ? AppStrings.milkSoldToday
                  : AppStrings.milkSoldGeneric,
              value: AppNumberFormat.quantity(summary.milkSold),
              onTap: onViewSales,
            ),
            SummaryCard(
              icon: Icons.trending_up_rounded,
              color: AppColors.primaryGreen,
              label: isToday
                  ? AppStrings.incomeToday
                  : AppStrings.incomeGeneric,
              value: AppNumberFormat.money(summary.income),
              onTap: onViewSales,
            ),
            SummaryCard(
              icon: Icons.trending_down_rounded,
              color: AppColors.expenseRed,
              label: isToday
                  ? AppStrings.expensesToday
                  : AppStrings.expensesGeneric,
              value: AppNumberFormat.money(summary.expenses),
              onTap: onViewExpenses,
            ),
            SummaryCard(
              icon: Icons.savings_outlined,
              color: _profitColor(),
              label: isToday
                  ? AppStrings.profitToday
                  : AppStrings.profitGeneric,
              value: AppNumberFormat.money(summary.profit),
            ),
            SummaryCard(
              icon: Icons.pets_outlined,
              color: AppColors.primaryDarkGreen,
              label: AppStrings.totalAnimals,
              value: AppNumberFormat.count(summary.totalAnimals),
              onTap: onViewAllAnimals,
            ),
            SummaryCard(
              icon: Icons.egg_outlined,
              color: AppColors.primaryGreen,
              label: AppStrings.milkingAnimals,
              value: AppNumberFormat.count(summary.milkingAnimals),
              onTap: onViewMilkingAnimals,
            ),
            SummaryCard(
              icon: Icons.medical_services_outlined,
              color: AppColors.warningOrange,
              label: AppStrings.sickAnimals,
              onTap: onViewSickAnimals,
              value: AppNumberFormat.count(summary.sickAnimals),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '(${AppStrings.unitLitres})',
              style: AppTextStyles.caption,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                AppStrings.milkProductionChartTitle,
                style: AppTextStyles.title,
                textAlign: TextAlign.right,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
            child: MilkProductionChart(
              values: chartValues,
              labels: chartLabels,
              showValueLabels: true,
            ),
          ),
        ),
        const SizedBox(height: 24),
        SectionHeading(title: AppStrings.quickActions),
        const SizedBox(height: 12),
        GridView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            mainAxisExtent: 132,
          ),
          children: [
            QuickActionButton(
              icon: Icons.water_drop_outlined,
              color: AppColors.milkBlue,
              label: AppStrings.milkEntry,
              onTap: onAddMilkEntry,
            ),
            QuickActionButton(
              icon: Icons.point_of_sale_outlined,
              color: AppColors.primaryGreen,
              label: AppStrings.saleEntry,
              onTap: onAddSale,
            ),
            QuickActionButton(
              icon: Icons.receipt_long_outlined,
              color: AppColors.expenseRed,
              label: AppStrings.expenseEntry,
              onTap: onAddExpense,
            ),
            QuickActionButton(
              icon: Icons.add_circle_outline,
              color: AppColors.primaryDarkGreen,
              label: AppStrings.newAnimal,
              onTap: onAddAnimal,
            ),
            QuickActionButton(
              icon: Icons.healing_outlined,
              color: AppColors.medicinePurple,
              label: AppStrings.treatmentEntry,
              onTap: onAddTreatment,
            ),
            QuickActionButton(
              icon: Icons.medication_outlined,
              color: AppColors.medicinePurple,
              label: AppStrings.medicineEntry,
              onTap: onAddMedicine,
            ),
          ],
        ),
      ],
    );
  }
}
