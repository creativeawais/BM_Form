class MilkAnimalStats {
  const MilkAnimalStats({
    required this.total,
    required this.average,
    required this.entryCount,
  });

  factory MilkAnimalStats.fromMap(Map<String, dynamic> map) {
    return MilkAnimalStats(
      total: (map['total_qty'] as num).toDouble(),
      average: (map['avg_qty'] as num).toDouble(),
      entryCount: (map['entry_count'] as num).toInt(),
    );
  }

  final double total;
  final double average;
  final int entryCount;
}
