// Result row of the animal_feed_cost_breakdown(p_animal_id) RPC -- one row
// per item, lifetime totals. Read-only, so there's no writeMap.
class AnimalFeedCostBreakdown {
  const AnimalFeedCostBreakdown({
    required this.itemKey,
    required this.itemNameUrdu,
    required this.totalQty,
    required this.totalCost,
  });

  factory AnimalFeedCostBreakdown.fromMap(Map<String, dynamic> map) {
    return AnimalFeedCostBreakdown(
      itemKey: map['item_key'] as String,
      itemNameUrdu: map['item_name_urdu'] as String,
      totalQty: (map['total_qty'] as num).toDouble(),
      totalCost: (map['total_cost'] as num).toDouble(),
    );
  }

  final String itemKey;
  final String itemNameUrdu;
  final double totalQty;
  final double totalCost;
}
