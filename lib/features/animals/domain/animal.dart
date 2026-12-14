class Animal {
  const Animal({
    required this.id,
    required this.farmId,
    required this.tagNumber,
    required this.status,
    required this.isMilking,
    required this.isPregnant,
    required this.healthStatus,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    this.name,
    this.imagePath,
    this.animalType,
    this.breed,
    this.gender,
    this.dateOfBirth,
    this.purchaseDate,
    this.purchasePrice,
    this.sourceSeller,
    this.color,
    this.weight,
    this.notes,
    this.createdBy,
    this.deletedAt,
    this.avgDailyMilk = 0,
  });

  factory Animal.fromMap(Map<String, dynamic> map) {
    return Animal(
      id: map['id'] as String,
      farmId: map['farm_id'] as String,
      tagNumber: map['tag_number'] as String,
      name: map['name'] as String?,
      imagePath: map['image_path'] as String?,
      animalType: map['animal_type'] as String?,
      breed: map['breed'] as String?,
      gender: map['gender'] as String?,
      dateOfBirth: map['date_of_birth'] != null
          ? DateTime.parse(map['date_of_birth'] as String)
          : null,
      purchaseDate: map['purchase_date'] != null
          ? DateTime.parse(map['purchase_date'] as String)
          : null,
      purchasePrice: map['purchase_price'] != null
          ? (map['purchase_price'] as num).toDouble()
          : null,
      sourceSeller: map['source_seller'] as String?,
      color: map['color'] as String?,
      weight: map['weight'] != null ? (map['weight'] as num).toDouble() : null,
      status: map['status'] as String,
      isMilking: map['is_milking'] as bool,
      isPregnant: map['is_pregnant'] as bool,
      healthStatus: map['health_status'] as String,
      notes: map['notes'] as String?,
      isActive: map['is_active'] as bool,
      createdAt: DateTime.parse(map['created_at'] as String),
      // Falls back to created_at for the list_animals RPC result, which
      // doesn't select updated_at (list cards don't need it -- only the
      // image cache-busting query param does, and that's a profile/form
      // concern where the row is fetched directly with every column).
      updatedAt: map['updated_at'] != null
          ? DateTime.parse(map['updated_at'] as String)
          : DateTime.parse(map['created_at'] as String),
      createdBy: map['created_by'] as String?,
      deletedAt: map['deleted_at'] != null
          ? DateTime.parse(map['deleted_at'] as String)
          : null,
      avgDailyMilk: map['avg_daily_milk'] != null
          ? (map['avg_daily_milk'] as num).toDouble()
          : 0,
    );
  }

  final String id;
  final String farmId;
  final String tagNumber;
  final String? name;
  final String? imagePath;
  final String? animalType;
  final String? breed;
  final String? gender;
  final DateTime? dateOfBirth;
  final DateTime? purchaseDate;
  final double? purchasePrice;
  final String? sourceSeller;
  final String? color;
  final double? weight;
  final String status;
  final bool isMilking;
  final bool isPregnant;
  final String healthStatus;
  final String? notes;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? createdBy;
  final DateTime? deletedAt;
  final double avgDailyMilk;

  String get displayName =>
      (name != null && name!.trim().isNotEmpty) ? name! : tagNumber;

  /// e.g. "3 سال 2 ماہ" -- Urdu, digits stay English.
  String get age {
    final dob = dateOfBirth;
    if (dob == null) return '—';
    final now = DateTime.now();
    var years = now.year - dob.year;
    var months = now.month - dob.month;
    if (now.day < dob.day) months -= 1;
    if (months < 0) {
      years -= 1;
      months += 12;
    }
    if (years <= 0 && months <= 0) return 'ایک ماہ سے کم';
    final parts = <String>[];
    if (years > 0) parts.add('$years سال');
    if (months > 0) parts.add('$months ماہ');
    return parts.join(' ');
  }

  Animal copyWith({
    String? tagNumber,
    String? name,
    String? imagePath,
    bool clearImagePath = false,
    String? animalType,
    String? breed,
    String? gender,
    DateTime? dateOfBirth,
    DateTime? purchaseDate,
    double? purchasePrice,
    String? sourceSeller,
    String? color,
    double? weight,
    String? status,
    bool? isMilking,
    bool? isPregnant,
    String? healthStatus,
    String? notes,
    DateTime? updatedAt,
  }) {
    return Animal(
      id: id,
      farmId: farmId,
      tagNumber: tagNumber ?? this.tagNumber,
      name: name ?? this.name,
      imagePath: clearImagePath ? null : (imagePath ?? this.imagePath),
      animalType: animalType ?? this.animalType,
      breed: breed ?? this.breed,
      gender: gender ?? this.gender,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      purchaseDate: purchaseDate ?? this.purchaseDate,
      purchasePrice: purchasePrice ?? this.purchasePrice,
      sourceSeller: sourceSeller ?? this.sourceSeller,
      color: color ?? this.color,
      weight: weight ?? this.weight,
      status: status ?? this.status,
      isMilking: isMilking ?? this.isMilking,
      isPregnant: isPregnant ?? this.isPregnant,
      healthStatus: healthStatus ?? this.healthStatus,
      notes: notes ?? this.notes,
      isActive: isActive,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      createdBy: createdBy,
      deletedAt: deletedAt,
      avgDailyMilk: avgDailyMilk,
    );
  }

  /// Columns the form screen is allowed to write. farm_id/id/created_*/
  /// is_active/deleted_at/updated_at are server-managed or set separately.
  /// image_path is written separately by the upload step, not here.
  Map<String, dynamic> toWriteMap() {
    String? dateOnly(DateTime? d) => d?.toIso8601String().split('T').first;

    return {
      'tag_number': tagNumber,
      'name': name,
      'animal_type': animalType,
      'breed': breed,
      'gender': gender,
      'date_of_birth': dateOnly(dateOfBirth),
      'purchase_date': dateOnly(purchaseDate),
      'purchase_price': purchasePrice,
      'source_seller': sourceSeller,
      'color': color,
      'weight': weight,
      'status': status,
      'is_milking': isMilking,
      'is_pregnant': isPregnant,
      'health_status': healthStatus,
      'notes': notes,
    };
  }
}
