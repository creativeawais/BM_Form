class FeedEntry {
  const FeedEntry({
    required this.id,
    required this.farmId,
    required this.animalId,
    required this.feedDate,
    required this.itemKey,
    required this.quantity,
    required this.ratePerUnit,
    required this.totalCost,
    required this.createdAt,
    required this.updatedAt,
    this.notes,
    this.createdBy,
  });

  factory FeedEntry.fromMap(Map<String, dynamic> map) {
    return FeedEntry(
      id: map['id'] as String,
      farmId: map['farm_id'] as String,
      animalId: map['animal_id'] as String,
      feedDate: DateTime.parse(map['feed_date'] as String),
      itemKey: map['item_key'] as String,
      quantity: (map['quantity'] as num).toDouble(),
      ratePerUnit: (map['rate_per_unit'] as num).toDouble(),
      // Generated column -- always read, never written.
      totalCost: (map['total_cost'] as num).toDouble(),
      notes: map['notes'] as String?,
      createdBy: map['created_by'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  final String id;
  final String farmId;
  final String animalId;
  final DateTime feedDate;
  final String itemKey;
  final double quantity;
  final double ratePerUnit;
  final double totalCost;
  final String? notes;
  final String? createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;

  static String dateOnly(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  /// Row shape for upsert -- never includes id/total_cost/created_*/updated_at,
  /// which are server-managed or generated. rate_per_unit is copied in at
  /// write time (not looked up from feed_rates later) so a past day's cost
  /// survives a future rate change.
  static Map<String, dynamic> writeMap({
    required String farmId,
    required String animalId,
    required DateTime feedDate,
    required String itemKey,
    required double quantity,
    required double ratePerUnit,
    String? notes,
  }) {
    return {
      'farm_id': farmId,
      'animal_id': animalId,
      'feed_date': dateOnly(feedDate),
      'item_key': itemKey,
      'quantity': quantity,
      'rate_per_unit': ratePerUnit,
      'notes': ?notes,
    };
  }
}
