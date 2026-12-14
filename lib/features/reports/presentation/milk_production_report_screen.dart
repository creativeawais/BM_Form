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

class MilkProductionReportScreen extends ConsumerWidget {
  const MilkProductionReportScreen({super.key});

  String _periodLabel(DateTime start, DateTime end) {
    final f = DateFormat('dd/MM/yyyy');
    return '${f.format(start)} - ${f.format(end)}';
  }

  Future<void> _exportPdf(WidgetRef ref, Map<String, dynamic> data) async {
    final range = ref.read(reportsDateRangeProvider);
    final farmName = ref.read(farmNameProvider).valueOrNull ?? AppStrings.appName;
    final animalSeries = (data['animal_series'] as List).cast<Map<String, dynamic>>();
    await ExportService.exportReportPdf(
      farmName: farmName,
      reportTitle: AppStrings.milkProducedGeneric,
      periodLabel: _periodLabel(range.start, range.end),
      summary: [
        MapEntry(AppStrings.totalMilkProduced, AppNumberFormat.quantity((data['total_milk'] as num))),
        MapEntry(AppStrings.dailyAverage, AppNumberFormat.quantity((data['daily_average'] as num))),
      ],
      tableHeaders: [AppStrings.fieldTagNumber, AppStrings.fieldAnimalName, AppStrings.totalMilkProduced],
      tableRows: [
        for (final row in animalSeries)
          [
            (row['tag_number'] ?? '').toString(),
            (row['name'] ?? '').toString(),
            AppNumberFormat.quantity((row['total'] as num? ?? 0)),
          ],
      ],
    );
  }

  Future<void> _exportCsv(WidgetRef ref, Map<String, dynamic> data) async {
    final animalSeries = (data['animal_series'] as List).cast<Map<String, dynamic>>();
    await ExportService.exportReportCsv(
      reportTitle: AppStrings.milkProducedGeneric,
      headers: const ['tag_number', 'name', 'total_milk'],
      rows: [
        for (final row in animalSeries) [row['tag_number'], row['name'], row['total']],
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reportAsync = ref.watch(milkProductionReportProvider);

    return ReportScaffold(
      title: AppStrings.milkProducedGeneric,
      onExportPdf: reportAsync.valueOrNull == null ? null : () => _exportPdf(ref, reportAsync.value!),
      onExportCsv: reportAsync.valueOrNull == null ? null : () => _exportCsv(ref, reportAsync.value!),
      child: reportAsync.when(
        loading: () => const _Skeleton(),
        error: (_, _) => ErrorStateView(onRetry: () => ref.invalidate(milkProductionReportProvider)),
        data: (data) {
          final totalMilk = (data['total_milk'] as num).toDouble();
          final dateSeries = (data['date_series'] as List).cast<Map<String, dynamic>>();
          final animalSeries = (data['animal_series'] as List).cast<Map<String, dynamic>>();
          final highest = data['highest_animal'] as Map<String, dynamic>?;
          final lowest = data['lowest_animal'] as Map<String, dynamic>?;

          if (totalMilk == 0 && dateSeries.isEmpty) {
            return const EmptyStateView(message: AppStrings.noRecordsInPeriod, icon: Icons.water_drop_outlined);
          }

          return RefreshIndicator(
            color: AppColors.primaryGreen,
            onRefresh: () async => ref.invalidate(milkProductionReportProvider),
            child: ListView(
              children: [
                GridView(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    mainAxisExtent: 132,
                  ),
                  children: [
                    SummaryCard(
                      icon: Icons.water_drop_outlined,
                      color: AppColors.milkBlue,
                      label: AppStrings.totalMilkProduced,
                      value: AppNumberFormat.quantity(totalMilk),
                    ),
                    SummaryCard(
                      icon: Icons.calendar_today_outlined,
                      color: AppColors.primaryGreen,
                      label: AppStrings.dailyAverage,
                      value: AppNumberFormat.quantity((data['daily_average'] as num).toDouble()),
                    ),
                    SummaryCard(
                      icon: Icons.wb_sunny_outlined,
                      color: AppColors.warningOrange,
                      label: AppStrings.morning,
                      value: AppNumberFormat.quantity((data['morning_total'] as num).toDouble()),
                    ),
                    SummaryCard(
                      icon: Icons.nights_stay_outlined,
                      color: AppColors.primaryDarkGreen,
                      label: AppStrings.evening,
                      value: AppNumberFormat.quantity((data['evening_total'] as num).toDouble()),
                    ),
                  ],
                ),
                if (highest != null || lowest != null) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      if (highest != null)
                        Expanded(child: _RankCard(title: AppStrings.highestProducer, animal: highest, color: AppColors.primaryGreen)),
                      if (highest != null && lowest != null) const SizedBox(width: 12),
                      if (lowest != null)
                        Expanded(child: _RankCard(title: AppStrings.lowestProducer, animal: lowest, color: AppColors.expenseRed)),
                    ],
                  ),
                ],
                if (dateSeries.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text(AppStrings.milkProductionChartTitle, style: AppTextStyles.title, textAlign: TextAlign.right),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
                      child: MilkProductionChart(
                        values: [for (final p in dateSeries) (p['total'] as num).toDouble()],
                        labels: [for (final p in dateSeries) DateFormat('d/M').format(DateTime.parse(p['date'] as String))],
                      ),
                    ),
                  ),
                ],
                if (animalSeries.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text(AppStrings.milkRanking, style: AppTextStyles.title, textAlign: TextAlign.right),
                  const SizedBox(height: 12),
                  Card(
                    child: Column(
                      children: [
                        for (final row in animalSeries)
                          ListTile(
                            title: Text('${row['name']} (${row['tag_number']})', textAlign: TextAlign.right),
                            trailing: Text(
                              AppNumberFormat.quantity((row['total'] as num).toDouble()),
                              style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700),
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

class _RankCard extends StatelessWidget {
  const _RankCard({required this.title, required this.animal, required this.color});
  final String title;
  final Map<String, dynamic> animal;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(title, style: AppTextStyles.caption),
            const SizedBox(height: 8),
            Text('${animal['name']} (${animal['tag_number']})', style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700), textAlign: TextAlign.right),
            const SizedBox(height: 6),
            Text(
              AppNumberFormat.quantity((animal['total'] as num).toDouble()),
              style: AppTextStyles.title.copyWith(color: color),
              textDirection: TextDirection.ltr,
            ),
          ],
        ),
      ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        GridView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            mainAxisExtent: 132,
          ),
          children: const [SkeletonBox(height: 132), SkeletonBox(height: 132), SkeletonBox(height: 132), SkeletonBox(height: 132)],
        ),
        const SizedBox(height: 20),
        const SkeletonBox(height: 220),
      ],
    );
  }
}
