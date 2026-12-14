// Result row of the customer_balances() RPC. Read-only.
class CustomerBalance {
  const CustomerBalance({
    required this.customerId,
    required this.totalPurchased,
    required this.totalPaid,
    required this.remainingBalance,
  });

  factory CustomerBalance.fromMap(Map<String, dynamic> map) {
    return CustomerBalance(
      customerId: map['customer_id'] as String,
      totalPurchased: (map['total_purchased'] as num).toDouble(),
      totalPaid: (map['total_paid'] as num).toDouble(),
      remainingBalance: (map['remaining_balance'] as num).toDouble(),
    );
  }

  final String customerId;
  final double totalPurchased;
  final double totalPaid;
  final double remainingBalance;

  static const zero = CustomerBalance(
    customerId: '',
    totalPurchased: 0,
    totalPaid: 0,
    remainingBalance: 0,
  );
}
