class ChartPoint {
  const ChartPoint({required this.day, required this.qty});

  factory ChartPoint.fromMap(Map<String, dynamic> map) {
    return ChartPoint(
      day: DateTime.parse(map['day'] as String),
      qty: (map['qty'] as num).toDouble(),
    );
  }

  final DateTime day;
  final double qty;
}
