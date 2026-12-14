class Supplier {
  const Supplier({
    required this.id,
    required this.farmId,
    required this.name,
    required this.openingBalance,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    this.companyName,
    this.phone,
    this.address,
    this.notes,
    this.createdBy,
  });

  factory Supplier.fromMap(Map<String, dynamic> map) {
    return Supplier(
      id: map['id'] as String,
      farmId: map['farm_id'] as String,
      name: map['name'] as String,
      companyName: map['company_name'] as String?,
      phone: map['phone'] as String?,
      address: map['address'] as String?,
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
  final String? companyName;
  final String? phone;
  final String? address;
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
      'company_name': companyName,
      'phone': phone,
      'address': address,
      'opening_balance': openingBalance,
      'notes': notes,
      'is_active': isActive,
    };
  }
}
