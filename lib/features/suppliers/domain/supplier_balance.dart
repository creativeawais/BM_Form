// Result row of the supplier_balances() RPC. Read-only.
class SupplierBalance {
  const SupplierBalance({
    required this.supplierId,
    required this.totalPurchased,
    required this.totalPaid,
    required this.remainingBalance,
  });

  factory SupplierBalance.fromMap(Map<String, dynamic> map) {
    return SupplierBalance(
      supplierId: map['supplier_id'] as String,
      totalPurchased: (map['total_purchased'] as num).toDouble(),
      totalPaid: (map['total_paid'] as num).toDouble(),
      remainingBalance: (map['remaining_balance'] as num).toDouble(),
    );
  }

  final String supplierId;
  final double totalPurchased;
  final double totalPaid;
  final double remainingBalance;

  static const zero = SupplierBalance(
    supplierId: '',
    totalPurchased: 0,
    totalPaid: 0,
    remainingBalance: 0,
  );
}
