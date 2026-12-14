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

class MilkSalesReportScreen extends ConsumerWidget {
  const MilkSalesReportScreen({super.key});

  String _periodLabel(DateTime start, DateTime end) {
    final f = DateFormat('dd/MM/yyyy');
    return '${f.format(start)} - ${f.format(end)}';
  }

  Future<void> _exportPdf(WidgetRef ref, Map<String, dynamic> data) async {
    final range = ref.read(reportsDateRangeProvider);
    final farmName = ref.read(farmNameProvider).valueOrNull ?? AppStrings.appName;
    final customerSeries = (data['customer_series'] as List).cast<Map<String, dynamic>>();
    await ExportService.exportReportPdf(
      farmName: farmName,
      reportTitle: AppStrings.milkSales,
      periodLabel: _periodLabel(range.start, range.end),
      summary: [
        MapEntry(AppStrings.totalLitres, AppNumberFormat.quantity((data['total_litres'] as num))),
        MapEntry(AppStrings.totalIncome, AppNumberFormat.precise((data['gross_amount'] as num))),
        MapEntry(AppStrings.remainingBalance, AppNumberFormat.precise((data['outstanding'] as num))),
      ],
      tableHeaders: [AppStrings.fieldCustomerName, AppStrings.totalLitres, AppStrings.totalIncome],
      tableRows: [
        for (final row in customerSeries)
          [
            (row['name'] ?? '').toString(),
            AppNumberFormat.quantity((row['litres'] as num? ?? 0)),
            AppNumberFormat.precise((row['amount'] as num? ?? 0)),
          ],
      ],
      totalRow: [
        AppStrings.totalLabel,
        AppNumberFormat.quantity((data['total_litres'] as num)),
        AppNumberFormat.precise((data['gross_amount'] as num)),
      ],
    );
  }

  Future<void> _exportCsv(WidgetRef ref, Map<String, dynamic> data) async {
    final customerSeries = (data['customer_series'] as List).cast<Map<String, dynamic>>();
    await ExportService.exportReportCsv(
      reportTitle: AppStrings.milkSales,
      headers: const ['customer', 'litres', 'amount'],
      rows: [
        for (final row in customerSeries) [row['name'], row['litres'], row['amount']],
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reportAsync = ref.watch(milkSalesReportProvider);

    return ReportScaffold(
      title: AppStrings.milkSales,
      onExportPdf: reportAsync.valueOrNull == null ? null : () => _exportPdf(ref, reportAsync.value!),
      onExportCsv: reportAsync.valueOrNull == null ? null : () => _exportCsv(ref, reportAsync.value!),
      child: reportAsync.when(
        loading: () => const _Skeleton(),
        error: (_, _) => ErrorStateView(onRetry: () => ref.invalidate(milkSalesReportProvider)),
        data: (data) {
          final totalLitres = (data['total_litres'] as num).toDouble();
          final dateSeries = (data['date_series'] as List).cast<Map<String, dynamic>>();
          final customerSeries = (data['customer_series'] as List).cast<Map<String, dynamic>>();

          if (totalLitres == 0 && dateSeries.isEmpty) {
            return const EmptyStateView(message: AppStrings.noRecordsInPeriod, icon: Icons.point_of_sale_outlined);
          }

          return RefreshIndicator(
            color: AppColors.primaryGreen,
            onRefresh: () async => ref.invalidate(milkSalesReportProvider),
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
                      icon: Icons.point_of_sale_outlined,
                      color: AppColors.milkBlue,
                      label: AppStrings.totalLitres,
                      value: AppNumberFormat.quantity(totalLitres),
                    ),
                    SummaryCard(
                      icon: Icons.trending_up_rounded,
                      color: AppColors.primaryGreen,
                      label: AppStrings.totalIncome,
                      value: AppNumberFormat.precise((data['gross_amount'] as num).toDouble()),
                    ),
                    SummaryCard(
                      icon: Icons.check_circle_outline,
                      color: AppColors.primaryDarkGreen,
                      label: AppStrings.receivedAmountLabel,
                      value: AppNumberFormat.precise((data['received_amount'] as num).toDouble()),
                    ),
                    SummaryCard(
                      icon: Icons.hourglass_bottom_outlined,
                      color: AppColors.expenseRed,
                      label: AppStrings.remainingBalance,
                      value: AppNumberFormat.precise((data['outstanding'] as num).toDouble()),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SummaryCard(
                  icon: Icons.price_change_outlined,
                  color: AppColors.warningOrange,
                  label: AppStrings.avgPricePerLitre,
                  value: AppNumberFormat.precise((data['avg_price_per_litre'] as num).toDouble()),
                ),
                if (dateSeries.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text(AppStrings.milkSales, style: AppTextStyles.title, textAlign: TextAlign.right),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
                      child: MilkProductionChart(
                        values: [for (final p in dateSeries) (p['litres'] as num).toDouble()],
                        labels: [for (final p in dateSeries) DateFormat('d/M').format(DateTime.parse(p['date'] as String))],
                      ),
                    ),
                  ),
                ],
                if (customerSeries.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text(AppStrings.customerWiseBreakdown, style: AppTextStyles.title, textAlign: TextAlign.right),
                  const SizedBox(height: 12),
                  Card(
                    child: Column(
                      children: [
                        for (final row in customerSeries)
                          ListTile(
                            title: Text(row['name'].toString(), textAlign: TextAlign.right),
                            subtitle: Text(
                              '${AppNumberFormat.quantity((row['litres'] as num).toDouble())} ${AppStrings.totalLitres}',
                              textAlign: TextAlign.right,
                            ),
                            trailing: Text(
                              AppNumberFormat.precise((row['amount'] as num).toDouble()),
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
