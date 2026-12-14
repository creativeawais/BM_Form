class Expense {
  const Expense({
    required this.id,
    required this.farmId,
    required this.categoryId,
    required this.title,
    required this.expenseDate,
    required this.amount,
    required this.createdAt,
    required this.updatedAt,
    this.supplier,
    this.paymentMethod,
    this.animalId,
    this.quantity,
    this.unit,
    this.receiptUrl,
    this.notes,
    this.createdBy,
  });

  factory Expense.fromMap(Map<String, dynamic> map) {
    return Expense(
      id: map['id'] as String,
      farmId: map['farm_id'] as String,
      categoryId: map['category_id'] as String,
      title: map['title'] as String,
      expenseDate: DateTime.parse(map['expense_date'] as String),
      amount: (map['amount'] as num).toDouble(),
      supplier: map['supplier'] as String?,
      paymentMethod: map['payment_method'] as String?,
      animalId: map['animal_id'] as String?,
      quantity: map['quantity'] != null ? (map['quantity'] as num).toDouble() : null,
      unit: map['unit'] as String?,
      receiptUrl: map['receipt_url'] as String?,
      notes: map['notes'] as String?,
      createdBy: map['created_by'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  final String id;
  final String farmId;
  final String categoryId;
  final String title;
  final DateTime expenseDate;
  final double amount;
  final String? supplier;
  final String? paymentMethod;
  final String? animalId;
  final double? quantity;
  final String? unit;
  final String? receiptUrl;
  final String? notes;
  final String? createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;

  static String dateOnly(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// farm_id/id/created_*/updated_at/deleted_at are server-managed.
  static Map<String, dynamic> writeMap({
    required String categoryId,
    required String title,
    required DateTime expenseDate,
    required double amount,
    String? supplier,
    String? paymentMethod,
    String? animalId,
    double? quantity,
    String? unit,
    String? receiptUrl,
    String? notes,
  }) {
    return {
      'category_id': categoryId,
      'title': title,
      'expense_date': dateOnly(expenseDate),
      'amount': amount,
      'supplier': supplier,
      'payment_method': paymentMethod,
      'animal_id': animalId,
      'quantity': quantity,
      'unit': unit,
      'receipt_url': receiptUrl,
      'notes': notes,
    };
  }
}
