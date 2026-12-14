class SupplierPurchase {
  const SupplierPurchase({
    required this.id,
    required this.farmId,
    required this.supplierId,
    required this.purchaseDate,
    required this.itemName,
    required this.bagCount,
    required this.bagWeightKg,
    required this.totalQuantityKg,
    required this.pricePerBag,
    required this.totalAmount,
    required this.paidAmount,
    required this.paymentStatus,
    required this.createdAt,
    required this.updatedAt,
    this.receiptUrl,
    this.notes,
    this.createdBy,
    this.estimatedMonthsLasting,
  });

  factory SupplierPurchase.fromMap(Map<String, dynamic> map) {
    return SupplierPurchase(
      id: map['id'] as String,
      farmId: map['farm_id'] as String,
      supplierId: map['supplier_id'] as String,
      purchaseDate: DateTime.parse(map['purchase_date'] as String),
      itemName: map['item_name'] as String,
      bagCount: map['bag_count'] as int,
      bagWeightKg: (map['bag_weight_kg'] as num).toDouble(),
      // Generated columns -- always read, never written.
      totalQuantityKg: (map['total_quantity_kg'] as num).toDouble(),
      pricePerBag: (map['price_per_bag'] as num).toDouble(),
      totalAmount: (map['total_amount'] as num).toDouble(),
      // Prefer the view's actual_* columns (derived from SUM(supplier_payments)
      // linked to this purchase) when present; fall back to the base table's
      // own paid_amount/payment_status for rows returned by insert/update,
      // which don't go through the view.
      paidAmount: (map['actual_paid_amount'] ?? map['paid_amount'] as num).toDouble(),
      paymentStatus: (map['actual_payment_status'] ?? map['payment_status']) as String,
      receiptUrl: map['receipt_url'] as String?,
      notes: map['notes'] as String?,
      createdBy: map['created_by'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
      estimatedMonthsLasting: map['estimated_months_lasting'] != null
          ? (map['estimated_months_lasting'] as num).toDouble()
          : null,
    );
  }

  final String id;
  final String farmId;
  final String supplierId;
  final DateTime purchaseDate;
  final String itemName;
  final int bagCount;
  final double bagWeightKg;
  final double totalQuantityKg;
  final double pricePerBag;
  final double totalAmount;
  final double paidAmount;
  final String paymentStatus;
  final String? receiptUrl;
  final String? notes;
  final String? createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;
  final double? estimatedMonthsLasting;

  double get remainingAmount => totalAmount - paidAmount;

  static String derivePaymentStatus(double paid, double total) {
    if (paid <= 0) return 'pending';
    if (paid >= total) return 'paid';
    return 'partial';
  }

  static String dateOnly(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Row shape for insert/update -- never includes id/total_quantity_kg/
  /// total_amount/created_*/updated_at, which are server-managed or generated.
  static Map<String, dynamic> writeMap({
    required String supplierId,
    required DateTime purchaseDate,
    required String itemName,
    required int bagCount,
    required double bagWeightKg,
    required double pricePerBag,
    required double paidAmount,
    required double totalAmount,
    String? receiptUrl,
    String? notes,
    double? estimatedMonthsLasting,
  }) {
    return {
      'supplier_id': supplierId,
      'purchase_date': dateOnly(purchaseDate),
      'item_name': itemName,
      'bag_count': bagCount,
      'bag_weight_kg': bagWeightKg,
      'price_per_bag': pricePerBag,
      'paid_amount': paidAmount,
      'payment_status': derivePaymentStatus(paidAmount, totalAmount),
      'receipt_url': receiptUrl,
      'notes': notes,
      'estimated_months_lasting': estimatedMonthsLasting,
    };
  }
}
