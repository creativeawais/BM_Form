import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../utils/app_number_format.dart';
import '../utils/chart_axis.dart';

// Kept generic (values + labels only) rather than depending on a
// dashboard-specific model, so later phases can reuse it for any daily trend.
class MilkProductionChart extends StatelessWidget {
  const MilkProductionChart({
    required this.values,
    required this.labels,
    this.showValueLabels = false,
    super.key,
  });

  final List<double> values;
  final List<String> labels;

  // Permanent per-point value labels read well with 7 points (dashboard's
  // weekly chart) but turn into overlapping clutter with 30+ points (report
  // date-series, the animal profile's 30-day chart) -- opt-in per caller.
  final bool showValueLabels;

  @override
  Widget build(BuildContext context) {
    final maxValue = values.fold<double>(0, (a, b) => a > b ? a : b);
    final leftInterval = niceStep((maxValue <= 0 ? 5.0 : maxValue * 1.2) / 4);
    final maxY = leftInterval * 4;

    final spots = List<FlSpot>.generate(
      values.length,
      (i) => FlSpot(i.toDouble(), values[i]),
    );

    final barData = LineChartBarData(
      spots: spots,
      isCurved: true,
      color: AppColors.primaryGreen,
      barWidth: 3,
      dotData: FlDotData(
        show: true,
        getDotPainter: (spot, percent, bar, index) => FlDotCirclePainter(
          radius: 4,
          color: AppColors.white,
          strokeWidth: 2.5,
          strokeColor: AppColors.primaryGreen,
        ),
      ),
      // minY is 0, so the area fill's default cut-off (the chart floor)
      // already clamps the gradient at zero -- it never draws below it.
      belowBarData: BarAreaData(
        show: true,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.primaryGreen.withValues(alpha: 0.28),
            AppColors.primaryGreen.withValues(alpha: 0.02),
          ],
        ),
      ),
    );

    final lastIndex = spots.length - 1;

    return SizedBox(
      height: 210,
      // fl_chart plots the first/last point flush with the plot area's
      // edges, so their labels get centered right at the boundary and clip.
      // Horizontal padding plus a small minX/maxX margin gives them room.
      // Extra top padding reserves room for the per-point value labels
      // sitting above each dot (and the pill on the last point).
      child: Padding(
        padding: EdgeInsets.only(right: 10, top: showValueLabels ? 30 : 4),
        child: LineChart(
          LineChartData(
            minX: -0.5,
            maxX: values.length - 0.5,
            minY: 0,
            maxY: maxY,
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              horizontalInterval: leftInterval,
              getDrawingHorizontalLine: (value) => const FlLine(
                color: AppColors.border,
                strokeWidth: 1,
              ),
            ),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 34,
                  interval: leftInterval,
                  getTitlesWidget: (value, meta) {
                    if (value < 0) return const SizedBox.shrink();
                    return Text(
                      axisLabel(value),
                      style: AppTextStyles.caption,
                      textDirection: TextDirection.ltr,
                    );
                  },
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  // Generous reservedSize so Nastaliq day names (پیر، منگل...)
                  // render fully instead of clipping against the axis edge.
                  reservedSize: 40,
                  // Without an explicit interval, fl_chart picks its own
                  // step from the -0.5..count-0.5 range (added for edge
                  // padding) and can land on non-integer ticks, which round
                  // to the same day index twice -- hence "Sunday" and
                  // "Saturday" both appearing at both ends.
                  interval: 1,
                  getTitlesWidget: (value, meta) {
                    if ((value - value.roundToDouble()).abs() > 0.01) {
                      return const SizedBox.shrink();
                    }
                    final index = value.round();
                    if (index < 0 || index >= labels.length) {
                      return const SizedBox.shrink();
                    }
                    return Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        labels[index],
                        style: AppTextStyles.caption,
                        softWrap: false,
                        overflow: TextOverflow.visible,
                      ),
                    );
                  },
                ),
              ),
            ),
            lineBarsData: [barData],
            showingTooltipIndicators: !showValueLabels
                ? []
                : [
                    for (var i = 0; i < spots.length; i++)
                      ShowingTooltipIndicators([LineBarSpot(barData, 0, spots[i])]),
                  ],
            lineTouchData: LineTouchData(
              handleBuiltInTouches: !showValueLabels,
              touchTooltipData: LineTouchTooltipData(
                // false (not the chart-box-pinned default) so each label
                // renders directly above its own point -- pinning them all
                // to the box's top edge is what produced the earlier bug
                // (a stray row of raw numbers floating above the chart).
                showOnTopOfTheChartBoxArea: false,
                fitInsideHorizontally: true,
                fitInsideVertically: true,
                tooltipMargin: 12,
                tooltipPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                tooltipRoundedRadius: 999,
                getTooltipColor: (spot) =>
                    spot.x == lastIndex ? AppColors.primaryGreen : Colors.transparent,
                getTooltipItems: (touchedSpots) {
                  return touchedSpots.map((spot) {
                    final isLast = spot.x == lastIndex;
                    return LineTooltipItem(
                      AppNumberFormat.quantity(spot.y),
                      TextStyle(
                        color: isLast ? AppColors.white : AppColors.textMain,
                        fontWeight: isLast ? FontWeight.w800 : FontWeight.w600,
                        fontSize: isLast ? 12 : 10.5,
                      ),
                    );
                  }).toList();
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
