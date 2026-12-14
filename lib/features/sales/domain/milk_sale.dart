class MilkSale {
  const MilkSale({
    required this.id,
    required this.farmId,
    required this.customerId,
    required this.saleDate,
    required this.quantity,
    required this.pricePerLitre,
    required this.totalAmount,
    required this.receivedAmount,
    required this.paymentStatus,
    required this.shift,
    required this.createdAt,
    required this.updatedAt,
    this.paymentMethod,
    this.notes,
    this.createdBy,
  });

  factory MilkSale.fromMap(Map<String, dynamic> map) {
    return MilkSale(
      id: map['id'] as String,
      farmId: map['farm_id'] as String,
      customerId: map['customer_id'] as String,
      saleDate: DateTime.parse(map['sale_date'] as String),
      quantity: (map['quantity'] as num).toDouble(),
      pricePerLitre: (map['price_per_litre'] as num).toDouble(),
      // Generated column -- always read, never written.
      totalAmount: (map['total_amount'] as num).toDouble(),
      // received_amount/payment_status are trigger-maintained server-side
      // (recalc_sale_received/recalc_sale_status) from linked
      // customer_payments rows -- always read, never written by the app.
      receivedAmount: (map['received_amount'] as num).toDouble(),
      paymentStatus: map['payment_status'] as String,
      shift: map['shift'] as String,
      paymentMethod: map['payment_method'] as String?,
      notes: map['notes'] as String?,
      createdBy: map['created_by'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  final String id;
  final String farmId;
  final String customerId;
  final DateTime saleDate;
  final double quantity;
  final double pricePerLitre;
  final double totalAmount;
  final double receivedAmount;
  final String paymentStatus;
  final String shift;
  final String? paymentMethod;
  final String? notes;
  final String? createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;

  double get remainingAmount => totalAmount - receivedAmount;

  static const shifts = ['morning', 'afternoon', 'evening'];

  static String dateOnly(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Row shape for insert/update -- never includes id/total_amount/
  /// received_amount/payment_status/created_*/updated_at, which are
  /// server-managed, generated, or trigger-maintained. No uniqueness
  /// constraint on customer+date -- multiple sales (one per shift) per day
  /// are expected.
  static Map<String, dynamic> writeMap({
    required String customerId,
    required DateTime saleDate,
    required double quantity,
    required double pricePerLitre,
    required String shift,
    String? paymentMethod,
    String? notes,
  }) {
    return {
      'customer_id': customerId,
      'sale_date': dateOnly(saleDate),
      'quantity': quantity,
      'price_per_litre': pricePerLitre,
      'shift': shift,
      'payment_method': paymentMethod,
      'notes': notes,
    };
  }
}
