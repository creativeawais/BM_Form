class SupplierPayment {
  const SupplierPayment({
    required this.id,
    required this.farmId,
    required this.supplierId,
    required this.paymentDate,
    required this.amount,
    required this.createdAt,
    this.purchaseId,
    this.paymentMethod,
    this.notes,
    this.createdBy,
  });

  factory SupplierPayment.fromMap(Map<String, dynamic> map) {
    return SupplierPayment(
      id: map['id'] as String,
      farmId: map['farm_id'] as String,
      supplierId: map['supplier_id'] as String,
      purchaseId: map['purchase_id'] as String?,
      paymentDate: DateTime.parse(map['payment_date'] as String),
      amount: (map['amount'] as num).toDouble(),
      paymentMethod: map['payment_method'] as String?,
      notes: map['notes'] as String?,
      createdBy: map['created_by'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  final String id;
  final String farmId;
  final String supplierId;
  final String? purchaseId;
  final DateTime paymentDate;
  final double amount;
  final String? paymentMethod;
  final String? notes;
  final String? createdBy;
  final DateTime createdAt;

  static String dateOnly(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static Map<String, dynamic> writeMap({
    required String supplierId,
    required DateTime paymentDate,
    required double amount,
    String? purchaseId,
    String? paymentMethod,
    String? notes,
  }) {
    return {
      'supplier_id': supplierId,
      'purchase_id': purchaseId,
      'payment_date': dateOnly(paymentDate),
      'amount': amount,
      'payment_method': paymentMethod,
      'notes': notes,
    };
  }
}
