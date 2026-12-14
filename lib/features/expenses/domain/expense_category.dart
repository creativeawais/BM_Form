class ExpenseCategory {
  const ExpenseCategory({
    required this.id,
    required this.farmId,
    required this.nameUrdu,
    required this.nameKey,
    required this.isDefault,
    required this.isActive,
    required this.createdAt,
  });

  factory ExpenseCategory.fromMap(Map<String, dynamic> map) {
    return ExpenseCategory(
      id: map['id'] as String,
      farmId: map['farm_id'] as String,
      nameUrdu: map['name_urdu'] as String,
      nameKey: map['name_key'] as String,
      isDefault: map['is_default'] as bool,
      isActive: map['is_active'] as bool,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  final String id;
  final String farmId;
  final String nameUrdu;
  final String nameKey;
  final bool isDefault;
  final bool isActive;
  final DateTime createdAt;
}
