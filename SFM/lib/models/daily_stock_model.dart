class DailyStock {
  const DailyStock({
    this.id,
    required this.date,
    required this.feedType,
    required this.openingStock,
    required this.production,
    required this.loading,
  });

  final int? id;
  final String date;
  final String feedType;
  final double openingStock;
  final double production;
  final double loading;

  double get liveStock => openingStock + production - loading;

  DailyStock copyWith({
    int? id,
    String? date,
    String? feedType,
    double? openingStock,
    double? production,
    double? loading,
  }) {
    return DailyStock(
      id: id ?? this.id,
      date: date ?? this.date,
      feedType: feedType ?? this.feedType,
      openingStock: openingStock ?? this.openingStock,
      production: production ?? this.production,
      loading: loading ?? this.loading,
    );
  }

  factory DailyStock.fromMap(Map<String, Object?> map) {
    return DailyStock(
      id: map['id'] as int?,
      date: map['date'] as String,
      feedType: map['feed_type'] as String,
      openingStock: (map['opening_stock'] as num).toDouble(),
      production: (map['production'] as num).toDouble(),
      loading: (map['loading'] as num).toDouble(),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'date': date,
      'feed_type': feedType,
      'opening_stock': openingStock,
      'production': production,
      'loading': loading,
      'live_stock': liveStock,
    };
  }
}
