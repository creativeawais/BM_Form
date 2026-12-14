class FeedRate {
  const FeedRate({
    required this.id,
    required this.farmId,
    required this.itemKey,
    required this.itemNameUrdu,
    required this.defaultQty,
    required this.unit,
    required this.ratePerUnit,
    required this.effectiveFrom,
    required this.isActive,
    required this.isPooled,
    required this.createdAt,
    required this.updatedAt,
  });

  factory FeedRate.fromMap(Map<String, dynamic> map) {
    return FeedRate(
      id: map['id'] as String,
      farmId: map['farm_id'] as String,
      itemKey: map['item_key'] as String,
      itemNameUrdu: map['item_name_urdu'] as String,
      defaultQty: (map['default_qty'] as num).toDouble(),
      unit: map['unit'] as String,
      ratePerUnit: (map['rate_per_unit'] as num).toDouble(),
      effectiveFrom: DateTime.parse(map['effective_from'] as String),
      isActive: map['is_active'] as bool,
      isPooled: map['is_pooled'] as bool,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  final String id;
  final String farmId;
  final String itemKey;
  final String itemNameUrdu;
  final double defaultQty;
  final String unit;
  final double ratePerUnit;
  final DateTime effectiveFrom;
  final bool isActive;
  // Wanda/Silage: rate_per_unit is the TOTAL daily farm-wide amount, split
  // evenly across active animals by the nightly automation (see
  // generate_daily_feed_costs() in supabase/migrations) -- never entered or
  // edited per animal.
  final bool isPooled;
  final DateTime createdAt;
  final DateTime updatedAt;

  // sodium/calcium/white_gold are seeded with a fixed daily dose (100g) --
  // that's what the bulk entry screen's "apply to all" prefills. Pooled items
  // also carry defaultQty > 0 (fixed at 1) but are never manually editable --
  // callers must check isPooled first.
  bool get isFixedDose => defaultQty > 0;
}
