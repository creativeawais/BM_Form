class Medicine {
  const Medicine({
    required this.id,
    required this.farmId,
    required this.name,
    required this.unit,
    required this.currentStock,
    required this.minStockLevel,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    this.medicineType,
    this.manufacturer,
    this.purchasePrice,
    this.expiryDate,
    this.supplier,
    this.instructions,
    this.notes,
  });

  factory Medicine.fromMap(Map<String, dynamic> map) {
    return Medicine(
      id: map['id'] as String,
      farmId: map['farm_id'] as String,
      name: map['name'] as String,
      medicineType: map['medicine_type'] as String?,
      manufacturer: map['manufacturer'] as String?,
      unit: map['unit'] as String,
      currentStock: (map['current_stock'] as num).toDouble(),
      minStockLevel: (map['min_stock_level'] as num).toDouble(),
      purchasePrice: map['purchase_price'] != null ? (map['purchase_price'] as num).toDouble() : null,
      expiryDate: map['expiry_date'] != null ? DateTime.parse(map['expiry_date'] as String) : null,
      supplier: map['supplier'] as String?,
      instructions: map['instructions'] as String?,
      notes: map['notes'] as String?,
      isActive: map['is_active'] as bool,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  final String id;
  final String farmId;
  final String name;
  final String? medicineType;
  final String? manufacturer;
  final String unit;
  final double currentStock;
  final double minStockLevel;
  final double? purchasePrice;
  final DateTime? expiryDate;
  final String? supplier;
  final String? instructions;
  final String? notes;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isLowStock => currentStock <= minStockLevel;
  bool get isExpired => expiryDate != null && expiryDate!.isBefore(DateTime.now());
  bool get isExpiringSoon =>
      expiryDate != null && !isExpired && expiryDate!.difference(DateTime.now()).inDays <= 30;

  static String dateOnly(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Map<String, dynamic> toWriteMap() {
    return {
      'name': name,
      'medicine_type': medicineType,
      'manufacturer': manufacturer,
      'unit': unit,
      'current_stock': currentStock,
      'min_stock_level': minStockLevel,
      'purchase_price': purchasePrice,
      'expiry_date': expiryDate != null ? dateOnly(expiryDate!) : null,
      'supplier': supplier,
      'instructions': instructions,
      'notes': notes,
      'is_active': isActive,
    };
  }
}
