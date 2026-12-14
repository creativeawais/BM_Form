import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/app_number_format.dart';
import '../../../core/utils/chart_axis.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/error_state_view.dart';
import '../../../core/widgets/skeleton_box.dart';
import '../../dashboard/domain/date_range.dart';
import '../../dashboard/presentation/widgets/date_filter_bar.dart';
import 'providers/animal_analytics_providers.dart';

class AnimalAnalyticsScreen extends StatelessWidget {
  const AnimalAnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(AppStrings.animalAnalytics),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.center,
            labelColor: AppColors.primaryGreen,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.primaryGreen,
            labelPadding: const EdgeInsets.symmetric(horizontal: 18),
            labelStyle: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w700),
            unselectedLabelStyle: AppTextStyles.caption,
            tabs: const [
              Tab(text: AppStrings.milkRanking),
              Tab(text: AppStrings.costRanking),
              Tab(text: AppStrings.profitRanking),
            ],
          ),
        ),
        body: const TabBarView(
          children: [_MilkRankingTab(), _CostRankingTab(), _ProfitRankingTab()],
        ),
      ),
    );
  }
}

class _MilkRankingTab extends ConsumerWidget {
  const _MilkRankingTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final range = ref.watch(animalAnalyticsDateRangeProvider);
    final rankingAsync = ref.watch(animalAnalyticsMilkRankingProvider);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DateFilterBar(
            selected: range,
            onPresetSelected: (preset) {
              ref.read(animalAnalyticsDateRangeProvider.notifier).state = DashboardDateRange.forPreset(preset);
            },
            onCustomRangeSelected: (r) {
              ref.read(animalAnalyticsDateRangeProvider.notifier).state = r;
            },
          ),
          const SizedBox(height: 16),
          Expanded(
            child: rankingAsync.when(
              loading: () => const _ListSkeleton(),
              error: (_, _) => ErrorStateView(onRetry: () => ref.invalidate(animalAnalyticsMilkRankingProvider)),
              data: (rows) {
                if (rows.isEmpty) {
                  return const EmptyStateView(message: AppStrings.noRecordsInPeriod, icon: Icons.water_drop_outlined);
                }
                final sorted = [...rows]..sort((a, b) => (a['rank'] as int).compareTo(b['rank'] as int));
                return _RankedListView(
                  rows: sorted,
                  listTitle: AppStrings.milkRanking,
                  primaryValue: (row) => (row['total_milk'] as num).toDouble(),
                  primaryFormat: AppNumberFormat.quantity,
                  secondaryLabel: AppStrings.dailyAverage,
                  secondaryValue: (row) => AppNumberFormat.quantity((row['daily_average'] as num).toDouble()),
                  barColor: AppColors.primaryGreen,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CostRankingTab extends ConsumerWidget {
  const _CostRankingTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rankingAsync = ref.watch(animalAnalyticsProfitabilityProvider);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: rankingAsync.when(
        loading: () => const _ListSkeleton(),
        error: (_, _) => ErrorStateView(onRetry: () => ref.invalidate(animalAnalyticsProfitabilityProvider)),
        data: (rows) {
          if (rows.isEmpty) {
            return const EmptyStateView(message: AppStrings.noRecordsInPeriod, icon: Icons.receipt_long_outlined);
          }
          final sorted = [...rows]..sort((a, b) => (b['total_expenses'] as num).compareTo(a['total_expenses'] as num));
          return _RankedListView(
            rows: sorted,
            listTitle: AppStrings.costRanking,
            primaryValue: (row) => (row['total_expenses'] as num).toDouble(),
            primaryFormat: AppNumberFormat.precise,
            secondaryLabel: AppStrings.feedCostLabel,
            secondaryValue: (row) => AppNumberFormat.precise((row['feed_cost'] as num).toDouble()),
            barColor: AppColors.expenseRed,
          );
        },
      ),
    );
  }
}

class _ProfitRankingTab extends ConsumerWidget {
  const _ProfitRankingTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rankingAsync = ref.watch(animalAnalyticsProfitabilityProvider);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: rankingAsync.when(
        loading: () => const _ListSkeleton(),
        error: (_, _) => ErrorStateView(onRetry: () => ref.invalidate(animalAnalyticsProfitabilityProvider)),
        data: (rows) {
          if (rows.isEmpty) {
            return const EmptyStateView(message: AppStrings.noRecordsInPeriod, icon: Icons.trending_up_rounded);
          }
          final sorted = [...rows]..sort((a, b) => (b['net_profit'] as num).compareTo(a['net_profit'] as num));
          return _RankedListView(
            rows: sorted,
            listTitle: AppStrings.profitRanking,
            primaryValue: (row) => (row['net_profit'] as num).toDouble(),
            primaryFormat: AppNumberFormat.precise,
            secondaryLabel: AppStrings.totalIncome,
            secondaryValue: (row) => AppNumberFormat.precise((row['milk_income'] as num).toDouble()),
            barColor: AppColors.primaryGreen,
            colorByValueSign: true,
          );
        },
      ),
    );
  }
}

class _RankedListView extends StatelessWidget {
  const _RankedListView({
    required this.rows,
    required this.listTitle,
    required this.primaryValue,
    required this.primaryFormat,
    required this.secondaryLabel,
    required this.secondaryValue,
    required this.barColor,
    this.colorByValueSign = false,
  });

  final List<Map<String, dynamic>> rows;
  final String listTitle;
  final double Function(Map<String, dynamic>) primaryValue;
  final String Function(num) primaryFormat;
  final String secondaryLabel;
  final String Function(Map<String, dynamic>) secondaryValue;
  final Color barColor;
  final bool colorByValueSign;

  @override
  Widget build(BuildContext context) {
    final top = rows.take(5).toList();
    final maxVal = top.isEmpty
        ? 0.0
        : top.fold<double>(0, (a, r) => primaryValue(r) > a ? primaryValue(r) : a);
    final minVal = top.isEmpty
        ? 0.0
        : top.fold<double>(0, (a, r) => primaryValue(r) < a ? primaryValue(r) : a);
    final peak = maxVal.abs() > minVal.abs() ? maxVal.abs() : minVal.abs();
    // 3 divisions above zero (plus one below, only when negatives exist) so
    // the left axis reads as a handful of clean rounded numbers instead of
    // the previous unrounded max/4 steps that overlapped into an unreadable
    // smear -- especially bad once a large negative value stretched maxY.
    final interval = niceStep((peak <= 0 ? 5.0 : peak * 1.3) / 3);
    final topY = ((maxVal <= 0 ? 0 : maxVal) / interval).ceil() * interval + interval;
    final bottomY = minVal >= 0 ? 0.0 : -(((-minVal) / interval).ceil() * interval + interval);

    return ListView(
      children: [
        if (top.isNotEmpty) ...[
          Text(AppStrings.topProducers, style: AppTextStyles.title, textAlign: TextAlign.right),
          const SizedBox(height: 12),
          SizedBox(
                height: 240,
                child: Padding(
                  padding: const EdgeInsets.only(top: 24, right: 4),
                  child: BarChart(
                    BarChartData(
                      alignment: BarChartAlignment.spaceAround,
                      minY: bottomY,
                      maxY: topY,
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: interval,
                        getDrawingHorizontalLine: (value) => FlLine(
                          color: value == 0 ? AppColors.textSecondary : AppColors.border,
                          strokeWidth: value == 0 ? 1.2 : 1,
                        ),
                      ),
                      borderData: FlBorderData(show: false),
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
                            reservedSize: 40,
                            getTitlesWidget: (value, meta) {
                              final index = value.toInt();
                              if (index < 0 || index >= top.length) return const SizedBox.shrink();
                              final name = (top[index]['name'] ?? '').toString();
                              return Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  name,
                                  style: AppTextStyles.caption,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  softWrap: false,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      barTouchData: BarTouchData(
                        handleBuiltInTouches: false,
                        touchTooltipData: BarTouchTooltipData(
                          getTooltipColor: (_) => Colors.transparent,
                          tooltipPadding: EdgeInsets.zero,
                          tooltipMargin: 8,
                          fitInsideVertically: true,
                          getTooltipItem: (group, groupIndex, rod, rodIndex) => BarTooltipItem(
                            primaryFormat(rod.toY),
                            TextStyle(
                              color: colorByValueSign && rod.toY < 0 ? AppColors.expenseRed : AppColors.primaryDarkGreen,
                              fontWeight: FontWeight.w700,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ),
                      barGroups: [
                        for (var i = 0; i < top.length; i++)
                          BarChartGroupData(
                            x: i,
                            showingTooltipIndicators: const [0],
                            barRods: [
                              BarChartRodData(
                                toY: primaryValue(top[i]),
                                color: colorByValueSign && primaryValue(top[i]) < 0 ? AppColors.expenseRed : barColor,
                                width: 22,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
          ),
          const SizedBox(height: 24),
        ],
        Text(listTitle, style: AppTextStyles.title, textAlign: TextAlign.right),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              for (var i = 0; i < rows.length; i++)
                ListTile(
                  onTap: () => context.push('/animals/${rows[i]['animal_id']}'),
                  leading: CircleAvatar(
                    radius: 14,
                    backgroundColor: AppColors.lightGreenBg,
                    child: Text('${i + 1}', style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w700)),
                  ),
                  title: Text('${rows[i]['name']} (${rows[i]['tag_number']})', textAlign: TextAlign.right),
                  subtitle: Text('$secondaryLabel: ${secondaryValue(rows[i])}', textAlign: TextAlign.right),
                  trailing: Text(
                    primaryFormat(primaryValue(rows[i])),
                    style: AppTextStyles.body.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colorByValueSign && primaryValue(rows[i]) < 0 ? AppColors.expenseRed : null,
                    ),
                    textDirection: TextDirection.ltr,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _ListSkeleton extends StatelessWidget {
  const _ListSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: const [
        SkeletonBox(height: 180),
        SizedBox(height: 20),
        SkeletonBox(height: 300),
      ],
    );
  }
}
