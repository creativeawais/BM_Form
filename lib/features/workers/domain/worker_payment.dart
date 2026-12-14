class WorkerPayment {
  const WorkerPayment({
    required this.id,
    required this.farmId,
    required this.workerId,
    required this.paymentDate,
    required this.amount,
    required this.paymentType,
    required this.createdAt,
    this.forMonth,
    this.paymentMethod,
    this.notes,
    this.createdBy,
  });

  factory WorkerPayment.fromMap(Map<String, dynamic> map) {
    return WorkerPayment(
      id: map['id'] as String,
      farmId: map['farm_id'] as String,
      workerId: map['worker_id'] as String,
      paymentDate: DateTime.parse(map['payment_date'] as String),
      amount: (map['amount'] as num).toDouble(),
      paymentType: map['payment_type'] as String,
      forMonth: map['for_month'] != null ? DateTime.parse(map['for_month'] as String) : null,
      paymentMethod: map['payment_method'] as String?,
      notes: map['notes'] as String?,
      createdBy: map['created_by'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  final String id;
  final String farmId;
  final String workerId;
  final DateTime paymentDate;
  final double amount;
  final String paymentType;
  final DateTime? forMonth;
  final String? paymentMethod;
  final String? notes;
  final String? createdBy;
  final DateTime createdAt;

  static String dateOnly(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static Map<String, dynamic> writeMap({
    required String workerId,
    required DateTime paymentDate,
    required double amount,
    required String paymentType,
    DateTime? forMonth,
    String? paymentMethod,
    String? notes,
  }) {
    return {
      'worker_id': workerId,
      'payment_date': dateOnly(paymentDate),
      'amount': amount,
      'payment_type': paymentType,
      'for_month': forMonth != null ? dateOnly(DateTime(forMonth.year, forMonth.month, 1)) : null,
      'payment_method': paymentMethod,
      'notes': notes,
    };
  }
}
