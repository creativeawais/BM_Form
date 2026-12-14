import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../core/constants/app_strings.dart';
import '../../../core/providers/farm_provider.dart';
import '../../../core/services/export_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/app_number_format.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/error_state_view.dart';
import '../../../core/widgets/milk_production_chart.dart';
import '../../../core/widgets/skeleton_box.dart';
import '../../../core/widgets/summary_card.dart';
import 'providers/reports_providers.dart';
import 'widgets/report_scaffold.dart';

class ExpensesReportScreen extends ConsumerWidget {
  const ExpensesReportScreen({super.key});

  String _periodLabel(DateTime start, DateTime end) {
    final f = DateFormat('dd/MM/yyyy');
    return '${f.format(start)} - ${f.format(end)}';
  }

  Future<void> _exportPdf(WidgetRef ref, Map<String, dynamic> data) async {
    final range = ref.read(reportsDateRangeProvider);
    final farmName = ref.read(farmNameProvider).valueOrNull ?? AppStrings.appName;
    final categorySeries = (data['category_series'] as List).cast<Map<String, dynamic>>();
    await ExportService.exportReportPdf(
      farmName: farmName,
      reportTitle: AppStrings.expenses,
      periodLabel: _periodLabel(range.start, range.end),
      summary: [
        MapEntry(AppStrings.totalExpenses, AppNumberFormat.precise((data['total'] as num))),
      ],
      tableHeaders: [AppStrings.fieldCategory, AppStrings.totalExpenses],
      tableRows: [
        for (final row in categorySeries)
          [(row['name'] ?? '').toString(), AppNumberFormat.precise((row['amount'] as num? ?? 0))],
      ],
    );
  }

  Future<void> _exportCsv(WidgetRef ref, Map<String, dynamic> data) async {
    final categorySeries = (data['category_series'] as List).cast<Map<String, dynamic>>();
    await ExportService.exportReportCsv(
      reportTitle: AppStrings.expenses,
      headers: const ['category', 'amount'],
      rows: [
        for (final row in categorySeries) [row['name'], row['amount']],
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reportAsync = ref.watch(expensesReportProvider);

    return ReportScaffold(
      title: AppStrings.expenses,
      onExportPdf: reportAsync.valueOrNull == null ? null : () => _exportPdf(ref, reportAsync.value!),
      onExportCsv: reportAsync.valueOrNull == null ? null : () => _exportCsv(ref, reportAsync.value!),
      child: reportAsync.when(
        loading: () => const _Skeleton(),
        error: (_, _) => ErrorStateView(onRetry: () => ref.invalidate(expensesReportProvider)),
        data: (data) {
          final total = (data['total'] as num).toDouble();
          final dateSeries = (data['date_series'] as List).cast<Map<String, dynamic>>();
          final categorySeries = (data['category_series'] as List).cast<Map<String, dynamic>>();
          final animalSeries = (data['animal_series'] as List).cast<Map<String, dynamic>>();

          if (total == 0 && dateSeries.isEmpty) {
            return const EmptyStateView(message: AppStrings.noRecordsInPeriod, icon: Icons.receipt_long_outlined);
          }

          return RefreshIndicator(
            color: AppColors.primaryGreen,
            onRefresh: () async => ref.invalidate(expensesReportProvider),
            child: ListView(
              children: [
                SummaryCard(
                  icon: Icons.receipt_long_outlined,
                  color: AppColors.expenseRed,
                  label: AppStrings.totalExpenses,
                  value: AppNumberFormat.precise(total),
                ),
                if (dateSeries.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text(AppStrings.expenses, style: AppTextStyles.title, textAlign: TextAlign.right),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
                      child: MilkProductionChart(
                        values: [for (final p in dateSeries) (p['amount'] as num).toDouble()],
                        labels: [for (final p in dateSeries) DateFormat('d/M').format(DateTime.parse(p['date'] as String))],
                      ),
                    ),
                  ),
                ],
                if (categorySeries.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text(AppStrings.categoryBreakdown, style: AppTextStyles.title, textAlign: TextAlign.right),
                  const SizedBox(height: 12),
                  Card(
                    child: Column(
                      children: [
                        for (final row in categorySeries)
                          ListTile(
                            title: Text(row['name'].toString(), textAlign: TextAlign.right),
                            trailing: Text(
                              AppNumberFormat.precise((row['amount'] as num).toDouble()),
                              style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700, color: AppColors.expenseRed),
                              textDirection: TextDirection.ltr,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                if (animalSeries.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text(AppStrings.animals, style: AppTextStyles.title, textAlign: TextAlign.right),
                  const SizedBox(height: 12),
                  Card(
                    child: Column(
                      children: [
                        for (final row in animalSeries)
                          ListTile(
                            title: Text('${row['name']} (${row['tag_number']})', textAlign: TextAlign.right),
                            trailing: Text(
                              AppNumberFormat.precise((row['amount'] as num).toDouble()),
                              style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700, color: AppColors.expenseRed),
                              textDirection: TextDirection.ltr,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: const [
        SkeletonBox(height: 132),
        SizedBox(height: 20),
        SkeletonBox(height: 220),
      ],
    );
  }
}
