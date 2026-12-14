import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../core/constants/app_strings.dart';
import '../../../core/providers/farm_provider.dart';
import '../../../core/services/export_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/app_number_format.dart';
import '../../../core/utils/chart_axis.dart';
import '../../../core/widgets/error_state_view.dart';
import '../../../core/widgets/section_heading.dart';
import '../../../core/widgets/skeleton_box.dart';
import 'providers/reports_providers.dart';
import 'widgets/report_scaffold.dart';

// Two-bucket accounting model:
//   بکٹ 1 (دودھ کا منافع) = milk_income - feed_cost -- mirrors the
//     dashboard's daily P&L, just summed over the selected range.
//   بکٹ 2 (دیگر اخراجات / overhead) = treatment + vaccination + salary +
//     general expenses. Feed is NOT here -- it already belongs to bucket 1.
//   خالص منافع = بکٹ1 - بکٹ2.
//   جانور کی خریداری is a separate capital line, excluded from both.
class ProfitLossReportScreen extends ConsumerWidget {
  const ProfitLossReportScreen({super.key});

  String _periodLabel(DateTime start, DateTime end) {
    final f = DateFormat('dd/MM/yyyy');
    return '${f.format(start)} - ${f.format(end)}';
  }

  // مزدوری/ویکسین/علاج stay as their own dedicated-table-sourced lines;
  // everything else is the itemised per-category expenses breakdown the RPC
  // now returns instead of one lumped "general_cost" number.
  List<MapEntry<String, num>> _overheadBreakdown(Map<String, dynamic> data) => [
        MapEntry(AppStrings.salaryCostLabel, data['salary_cost'] as num),
        MapEntry(AppStrings.vaccinationCostLabel, data['vaccination_cost'] as num),
        MapEntry(AppStrings.treatmentCostLabel, data['treatment_cost'] as num),
        for (final c in (data['overhead_categories'] as List<dynamic>? ?? const []))
          MapEntry((c as Map<String, dynamic>)['name_urdu'] as String, c['amount'] as num),
      ];

  Future<void> _exportPdf(WidgetRef ref, Map<String, dynamic> data) async {
    final range = ref.read(reportsDateRangeProvider);
    final farmName = ref.read(farmNameProvider).valueOrNull ?? AppStrings.appName;
    await ExportService.exportReportPdf(
      farmName: farmName,
      reportTitle: AppStrings.profitAndLoss,
      periodLabel: _periodLabel(range.start, range.end),
      summary: [
        MapEntry(AppStrings.milkProfitLabel, AppNumberFormat.precise((data['milk_profit'] as num))),
        MapEntry(AppStrings.overheadExpensesLabel, AppNumberFormat.precise((data['overhead_total'] as num))),
        MapEntry(AppStrings.netProfit, AppNumberFormat.precise((data['net_profit'] as num))),
        MapEntry(AppStrings.animalPurchaseLabel, AppNumberFormat.precise((data['animal_purchase_total'] as num))),
      ],
      tableHeaders: [AppStrings.overheadExpensesLabel, AppStrings.totalExpenses],
      tableRows: [
        for (final e in _overheadBreakdown(data)) [e.key, AppNumberFormat.precise(e.value)],
      ],
    );
  }

  Future<void> _exportCsv(WidgetRef ref, Map<String, dynamic> data) async {
    await ExportService.exportReportCsv(
      reportTitle: AppStrings.profitAndLoss,
      headers: const ['source', 'amount'],
      rows: [
        ['milk_income', data['milk_income']],
        ['feed_cost', data['feed_cost']],
        ['milk_profit', data['milk_profit']],
        for (final e in _overheadBreakdown(data)) [e.key, e.value],
        ['overhead_total', data['overhead_total']],
        ['net_profit', data['net_profit']],
        ['animal_purchase_total', data['animal_purchase_total']],
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reportAsync = ref.watch(profitLossReportProvider);

    return ReportScaffold(
      title: AppStrings.profitAndLoss,
      onExportPdf: reportAsync.valueOrNull == null ? null : () => _exportPdf(ref, reportAsync.value!),
      onExportCsv: reportAsync.valueOrNull == null ? null : () => _exportCsv(ref, reportAsync.value!),
      child: reportAsync.when(
        loading: () => const _Skeleton(),
        error: (_, _) => ErrorStateView(onRetry: () => ref.invalidate(profitLossReportProvider)),
        data: (data) {
          final milkIncome = (data['milk_income'] as num).toDouble();
          final feedCost = (data['feed_cost'] as num).toDouble();
          final milkProfit = (data['milk_profit'] as num).toDouble();
          final overheadTotal = (data['overhead_total'] as num).toDouble();
          final netProfit = (data['net_profit'] as num).toDouble();
          final animalPurchaseTotal = (data['animal_purchase_total'] as num).toDouble();
          final overheadBreakdown = _overheadBreakdown(data).where((e) => e.value.toDouble() > 0).toList();
          final profitColor = netProfit >= 0 ? AppColors.primaryGreen : AppColors.expenseRed;

          return RefreshIndicator(
            color: AppColors.primaryGreen,
            onRefresh: () async => ref.invalidate(profitLossReportProvider),
            child: ListView(
              children: [
                SectionHeading(title: AppStrings.milkProfitLabel, icon: Icons.water_drop_outlined),
                const SizedBox(height: 12),
                _BigCard(
                  label: AppStrings.milkProfitLabel,
                  value: milkProfit,
                  color: AppColors.primaryGreen,
                  subtitle:
                      '${AppStrings.totalIncome}: ${AppNumberFormat.precise(milkIncome)}   •   ${AppStrings.feedCostLabel}: ${AppNumberFormat.precise(feedCost)}',
                ),
                const SizedBox(height: 24),
                SectionHeading(title: AppStrings.overheadExpensesLabel, icon: Icons.receipt_long_outlined),
                const SizedBox(height: 12),
                _BigCard(label: AppStrings.overheadExpensesLabel, value: overheadTotal, color: AppColors.expenseRed),
                if (overheadBreakdown.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        children: [
                          for (final e in overheadBreakdown)
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        AppNumberFormat.precise(e.value),
                                        style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700),
                                        textDirection: TextDirection.ltr,
                                      ),
                                      const Spacer(),
                                      Text(e.key, style: AppTextStyles.body, textAlign: TextAlign.right),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: LinearProgressIndicator(
                                      value: overheadTotal > 0 ? (e.value.toDouble() / overheadTotal).clamp(0, 1) : 0,
                                      backgroundColor: AppColors.border,
                                      color: AppColors.expenseRed,
                                      minHeight: 6,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
                if (milkIncome > 0 || overheadTotal > 0) ...[
                  const SizedBox(height: 24),
                  Builder(builder: (context) {
                    final peak = milkIncome > overheadTotal ? milkIncome : overheadTotal;
                    final interval = niceStep((peak <= 0 ? 5.0 : peak * 1.3) / 3);
                    final maxY = ((peak <= 0 ? 0 : peak) / interval).ceil() * interval + interval;
                    return SizedBox(
                      height: 240,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 24, right: 4),
                        child: BarChart(
                          BarChartData(
                            maxY: maxY,
                            barTouchData: BarTouchData(
                              handleBuiltInTouches: false,
                              touchTooltipData: BarTouchTooltipData(
                                getTooltipColor: (_) => Colors.transparent,
                                tooltipPadding: EdgeInsets.zero,
                                tooltipMargin: 8,
                                getTooltipItem: (group, groupIndex, rod, rodIndex) => BarTooltipItem(
                                  AppNumberFormat.precise(rod.toY),
                                  TextStyle(
                                    color: group.x == 0 ? AppColors.primaryDarkGreen : AppColors.expenseRed,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            ),
                            titlesData: FlTitlesData(
                              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              leftTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 38,
                                  interval: interval,
                                  getTitlesWidget: (value, meta) => Text(
                                    axisLabel(value),
                                    style: AppTextStyles.caption,
                                    textDirection: TextDirection.ltr,
                                  ),
                                ),
                              ),
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  // The old chart clipped Urdu labels into
                                  // broken glyph fragments because fl_chart's
                                  // default reservedSize doesn't leave enough
                                  // vertical room for Nastaliq's line-height --
                                  // this must be generous, same rule as every
                                  // other Urdu Text in the app.
                                  reservedSize: 40,
                                  getTitlesWidget: (value, meta) => Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(
                                      value == 0 ? AppStrings.totalIncome : AppStrings.overheadExpensesLabel,
                                      style: AppTextStyles.caption,
                                      textAlign: TextAlign.center,
                                      softWrap: false,
                                      overflow: TextOverflow.visible,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            gridData: FlGridData(
                              show: true,
                              drawVerticalLine: false,
                              horizontalInterval: interval,
                              getDrawingHorizontalLine: (value) => const FlLine(color: AppColors.border, strokeWidth: 1),
                            ),
                            borderData: FlBorderData(show: false),
                            barGroups: [
                              BarChartGroupData(x: 0, showingTooltipIndicators: const [0], barRods: [
                                BarChartRodData(toY: milkIncome, color: AppColors.primaryGreen, width: 40, borderRadius: BorderRadius.circular(6)),
                              ]),
                              BarChartGroupData(x: 1, showingTooltipIndicators: const [0], barRods: [
                                BarChartRodData(toY: overheadTotal, color: AppColors.expenseRed, width: 40, borderRadius: BorderRadius.circular(6)),
                              ]),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ],
                const SizedBox(height: 24),
                SectionHeading(title: AppStrings.netProfit, icon: Icons.account_balance_wallet_outlined),
                const SizedBox(height: 12),
                _BigCard(label: AppStrings.netProfit, value: netProfit, color: profitColor),
                const SizedBox(height: 24),
                SectionHeading(title: AppStrings.animalPurchaseLabel, icon: Icons.pets_outlined),
                const SizedBox(height: 12),
                _BigCard(
                  label: AppStrings.animalPurchaseLabel,
                  value: animalPurchaseTotal,
                  color: AppColors.primaryDarkGreen,
                  subtitle: AppStrings.animalPurchaseNote,
                ),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _BigCard extends StatelessWidget {
  const _BigCard({required this.label, required this.value, required this.color, this.subtitle});
  final String label;
  final double value;
  final Color color;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(label, style: AppTextStyles.body),
            const SizedBox(height: 8),
            Text(
              AppNumberFormat.precise(value),
              style: AppTextStyles.h1.copyWith(color: color, fontWeight: FontWeight.w800),
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.right,
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(subtitle!, style: AppTextStyles.caption, textAlign: TextAlign.right),
            ],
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
      children: const [
        SkeletonBox(height: 96),
        SizedBox(height: 12),
        SkeletonBox(height: 96),
        SizedBox(height: 12),
        SkeletonBox(height: 96),
        SizedBox(height: 12),
        SkeletonBox(height: 96),
      ],
    );
  }
}
