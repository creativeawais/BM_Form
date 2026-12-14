class Customer {
  const Customer({
    required this.id,
    required this.farmId,
    required this.name,
    required this.openingBalance,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    this.phone,
    this.address,
    this.defaultMilkPrice,
    this.dailyQty,
    this.notes,
    this.createdBy,
  });

  factory Customer.fromMap(Map<String, dynamic> map) {
    return Customer(
      id: map['id'] as String,
      farmId: map['farm_id'] as String,
      name: map['name'] as String,
      phone: map['phone'] as String?,
      address: map['address'] as String?,
      defaultMilkPrice:
          map['default_milk_price'] != null ? (map['default_milk_price'] as num).toDouble() : null,
      dailyQty: map['daily_qty'] != null ? (map['daily_qty'] as num).toDouble() : null,
      openingBalance: (map['opening_balance'] as num).toDouble(),
      notes: map['notes'] as String?,
      isActive: map['is_active'] as bool,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
      createdBy: map['created_by'] as String?,
    );
  }

  final String id;
  final String farmId;
  final String name;
  final String? phone;
  final String? address;
  final double? defaultMilkPrice;
  final double? dailyQty;
  final double openingBalance;
  final String? notes;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? createdBy;

  /// farm_id/id/created_*/updated_at are server-managed.
  Map<String, dynamic> toWriteMap() {
    return {
      'name': name,
      'phone': phone,
      'address': address,
      'default_milk_price': defaultMilkPrice,
      'daily_qty': dailyQty,
      'opening_balance': openingBalance,
      'notes': notes,
      'is_active': isActive,
    };
  }
}
