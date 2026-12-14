import 'chart_point.dart';

class DashboardSummary {
  const DashboardSummary({
    required this.milkProduced,
    required this.milkSold,
    required this.income,
    required this.expenses,
    required this.profit,
    required this.totalAnimals,
    required this.milkingAnimals,
    required this.sickAnimals,
    required this.chart,
  });

  factory DashboardSummary.fromMap(Map<String, dynamic> map) {
    return DashboardSummary(
      milkProduced: (map['milk_produced'] as num).toDouble(),
      milkSold: (map['milk_sold'] as num).toDouble(),
      income: (map['income'] as num).toDouble(),
      expenses: (map['expenses'] as num).toDouble(),
      profit: (map['profit'] as num).toDouble(),
      totalAnimals: (map['total_animals'] as num).toInt(),
      milkingAnimals: (map['milking_animals'] as num).toInt(),
      sickAnimals: (map['sick_animals'] as num).toInt(),
      chart: (map['chart'] as List)
          .map((e) => ChartPoint.fromMap(e as Map<String, dynamic>))
          .toList(),
    );
  }

  final double milkProduced;
  final double milkSold;
  final double income;
  final double expenses;
  final double profit;
  final int totalAnimals;
  final int milkingAnimals;
  final int sickAnimals;
  final List<ChartPoint> chart;
}
