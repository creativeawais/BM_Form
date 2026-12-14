// Result row of the animal_profitability(p_animal_id) RPC. Read-only.
class AnimalProfitability {
  const AnimalProfitability({
    required this.animalId,
    required this.daysOwned,
    required this.totalMilkQty,
    required this.milkIncome,
    required this.avgPricePerLitre,
    required this.feedCost,
    required this.treatmentCost,
    required this.vaccinationCost,
    required this.otherExpenses,
    required this.totalExpenses,
    required this.netProfit,
    this.purchasePrice,
    this.salePrice,
  });

  factory AnimalProfitability.fromMap(Map<String, dynamic> map) {
    return AnimalProfitability(
      animalId: map['animal_id'] as String,
      purchasePrice:
          map['purchase_price'] != null ? (map['purchase_price'] as num).toDouble() : null,
      salePrice: map['sale_price'] != null ? (map['sale_price'] as num).toDouble() : null,
      daysOwned: (map['days_owned'] as num).toInt(),
      totalMilkQty: (map['total_milk_qty'] as num).toDouble(),
      milkIncome: (map['milk_income'] as num).toDouble(),
      avgPricePerLitre: (map['avg_price_per_litre'] as num).toDouble(),
      feedCost: (map['feed_cost'] as num).toDouble(),
      treatmentCost: (map['treatment_cost'] as num).toDouble(),
      vaccinationCost: (map['vaccination_cost'] as num).toDouble(),
      otherExpenses: (map['other_expenses'] as num).toDouble(),
      totalExpenses: (map['total_expenses'] as num).toDouble(),
      netProfit: (map['net_profit'] as num).toDouble(),
    );
  }

  final String animalId;
  final double? purchasePrice;
  final double? salePrice;
  final int daysOwned;
  final double totalMilkQty;
  final double milkIncome;
  final double avgPricePerLitre;
  final double feedCost;
  final double treatmentCost;
  final double vaccinationCost;
  final double otherExpenses;
  final double totalExpenses;
  final double netProfit;

  double get totalIncome => milkIncome + (salePrice ?? 0);
}
