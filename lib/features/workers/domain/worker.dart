class Worker {
  const Worker({
    required this.id,
    required this.farmId,
    required this.name,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    this.phone,
    this.cnic,
    this.role,
    this.monthlySalary,
    this.joinDate,
    this.notes,
    this.createdBy,
  });

  factory Worker.fromMap(Map<String, dynamic> map) {
    return Worker(
      id: map['id'] as String,
      farmId: map['farm_id'] as String,
      name: map['name'] as String,
      phone: map['phone'] as String?,
      cnic: map['cnic'] as String?,
      role: map['role'] as String?,
      monthlySalary: map['monthly_salary'] != null ? (map['monthly_salary'] as num).toDouble() : null,
      joinDate: map['join_date'] != null ? DateTime.parse(map['join_date'] as String) : null,
      isActive: map['is_active'] as bool,
      notes: map['notes'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
      createdBy: map['created_by'] as String?,
    );
  }

  final String id;
  final String farmId;
  final String name;
  final String? phone;
  final String? cnic;
  final String? role;
  final double? monthlySalary;
  final DateTime? joinDate;
  final bool isActive;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? createdBy;

  static String dateOnly(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// farm_id/id/created_*/updated_at are server-managed.
  Map<String, dynamic> toWriteMap() {
    return {
      'name': name,
      'phone': phone,
      'cnic': cnic,
      'role': role,
      'monthly_salary': monthlySalary,
      'join_date': joinDate != null ? dateOnly(joinDate!) : null,
      'notes': notes,
      'is_active': isActive,
    };
  }
}
