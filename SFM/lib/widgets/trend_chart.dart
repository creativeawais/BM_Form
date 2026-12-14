import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../constants/app_formatters.dart';
import '../constants/app_strings.dart';

class TrendPoint {
  const TrendPoint({
    required this.date,
    required this.production,
    required this.loading,
  });

  final DateTime date;
  final double production;
  final double loading;
}

class TrendChart extends StatelessWidget {
  const TrendChart({super.key, required this.points});

  final List<TrendPoint> points;

  @override
  Widget build(BuildContext context) {
    final maxY = points.fold<double>(0, (max, point) {
      final dayMax = point.production > point.loading
          ? point.production
          : point.loading;
      return dayMax > max ? dayMax : max;
    });

    if (points.isEmpty) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      height: 210,
      child: BarChart(
        BarChartData(
          maxY: maxY == 0 ? 10 : maxY * 1.18,
          gridData: FlGridData(
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) =>
                const FlLine(color: Color(0xFFE7DFD4), strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
          barGroups: [
            for (var i = 0; i < points.length; i++)
              BarChartGroupData(
                x: i,
                barsSpace: 4,
                barRods: [
                  BarChartRodData(
                    toY: points[i].production,
                    width: 9,
                    borderRadius: BorderRadius.circular(3),
                    color: const Color(0xFF1B5E20),
                  ),
                  BarChartRodData(
                    toY: points[i].loading,
                    width: 9,
                    borderRadius: BorderRadius.circular(3),
                    color: const Color(0xFFD4A017),
                  ),
                ],
              ),
          ],
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 42,
                getTitlesWidget: (value, meta) {
                  return Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      AppFormatters.formatNumber(value),
                      style: const TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: 10,
                        color: Color(0xFF686057),
                      ),
                    ),
                  );
                },
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 34,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index < 0 || index >= points.length) {
                    return const SizedBox.shrink();
                  }
                  return Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      AppFormatters.displayDate
                          .format(points[index].date)
                          .substring(0, 5),
                      style: const TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: 10,
                        color: Color(0xFF686057),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => const Color(0xFF163B19),
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                final label = rodIndex == 0
                    ? AppStrings.production
                    : AppStrings.loading;
                return BarTooltipItem(
                  '$label\n${AppFormatters.formatNumber(rod.toY)}',
                  const TextStyle(color: Colors.white, fontSize: 11),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
