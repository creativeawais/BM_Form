import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/providers/farm_provider.dart';
import '../../../core/services/export_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/app_number_format.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/error_state_view.dart';
import '../../../core/widgets/skeleton_box.dart';
import 'providers/reports_providers.dart';

// This RPC is farm-wide/lifetime, not date-scoped -- it has no shared
// date-range filter, unlike the other report screens.
class AnimalProfitabilityReportScreen extends ConsumerWidget {
  const AnimalProfitabilityReportScreen({super.key});

  Future<void> _exportPdf(WidgetRef ref, List<Map<String, dynamic>> rows) async {
    final farmName = ref.read(farmNameProvider).valueOrNull ?? AppStrings.appName;
    await ExportService.exportReportPdf(
      farmName: farmName,
      reportTitle: AppStrings.reportAnimalProfit,
      periodLabel: '-',
      tableHeaders: [AppStrings.fieldTagNumber, AppStrings.fieldAnimalName, AppStrings.totalIncome, AppStrings.totalExpenses, AppStrings.netProfit],
      tableRows: [
        for (final row in rows)
          [
            (row['tag_number'] ?? '').toString(),
            (row['name'] ?? '').toString(),
            AppNumberFormat.precise((row['milk_income'] as num? ?? 0)),
            AppNumberFormat.precise((row['total_expenses'] as num? ?? 0)),
            AppNumberFormat.precise((row['net_profit'] as num? ?? 0)),
          ],
      ],
    );
  }

  Future<void> _exportCsv(List<Map<String, dynamic>> rows) async {
    await ExportService.exportReportCsv(
      reportTitle: AppStrings.reportAnimalProfit,
      headers: const ['tag_number', 'name', 'milk_income', 'total_expenses', 'net_profit'],
      rows: [
        for (final row in rows) [row['tag_number'], row['name'], row['milk_income'], row['total_expenses'], row['net_profit']],
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reportAsync = ref.watch(animalProfitabilityAllProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.reportAnimalProfit),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_outlined),
            tooltip: AppStrings.exportPdf,
            onPressed: reportAsync.valueOrNull == null ? null : () => _exportPdf(ref, reportAsync.value!),
          ),
          IconButton(
            icon: const Icon(Icons.table_chart_outlined),
            tooltip: AppStrings.exportCsv,
            onPressed: reportAsync.valueOrNull == null ? null : () => _exportCsv(reportAsync.value!),
          ),
        ],
      ),
      body: reportAsync.when(
        loading: () => ListView(
          padding: const EdgeInsets.all(16),
          children: const [SkeletonBox(height: 90), SizedBox(height: 12), SkeletonBox(height: 90), SizedBox(height: 12), SkeletonBox(height: 90)],
        ),
        error: (_, _) => ErrorStateView(onRetry: () => ref.invalidate(animalProfitabilityAllProvider)),
        data: (rows) {
          if (rows.isEmpty) {
            return const EmptyStateView(message: AppStrings.noRecordsInPeriod, icon: Icons.pets_outlined);
          }
          final sorted = [...rows]..sort((a, b) => (b['net_profit'] as num).compareTo(a['net_profit'] as num));

          return RefreshIndicator(
            color: AppColors.primaryGreen,
            onRefresh: () async => ref.invalidate(animalProfitabilityAllProvider),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: sorted.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final row = sorted[index];
                final netProfit = (row['net_profit'] as num).toDouble();
                final color = netProfit >= 0 ? AppColors.primaryGreen : AppColors.expenseRed;
                return Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => context.push('/animals/${row['animal_id']}'),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 28,
                                height: 28,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(color: AppColors.lightGreenBg, borderRadius: BorderRadius.circular(8)),
                                child: Text('${index + 1}', style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w700)),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${row['name']} (${row['tag_number']})',
                                  style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700),
                                  textAlign: TextAlign.right,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: _Metric(label: AppStrings.totalIncome, value: (row['milk_income'] as num).toDouble()),
                              ),
                              Expanded(
                                child: _Metric(label: AppStrings.totalExpenses, value: (row['total_expenses'] as num).toDouble()),
                              ),
                              Expanded(
                                child: _Metric(label: AppStrings.netProfit, value: netProfit, color: color),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value, this.color});
  final String label;
  final double value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(label, style: AppTextStyles.caption),
        const SizedBox(height: 2),
        Text(
          AppNumberFormat.precise(value),
          style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700, color: color),
          textDirection: TextDirection.ltr,
        ),
      ],
    );
  }
}
