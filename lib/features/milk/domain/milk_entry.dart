class MilkEntry {
  const MilkEntry({
    required this.id,
    required this.farmId,
    required this.animalId,
    required this.entryDate,
    required this.morningQty,
    required this.eveningQty,
    required this.afternoonQty,
    required this.totalQty,
    required this.createdAt,
    required this.updatedAt,
    this.fatPercentage,
    this.qualityNote,
    this.notes,
    this.createdBy,
  });

  factory MilkEntry.fromMap(Map<String, dynamic> map) {
    return MilkEntry(
      id: map['id'] as String,
      farmId: map['farm_id'] as String,
      animalId: map['animal_id'] as String,
      entryDate: DateTime.parse(map['entry_date'] as String),
      morningQty: (map['morning_qty'] as num).toDouble(),
      eveningQty: (map['evening_qty'] as num).toDouble(),
      afternoonQty: (map['afternoon_qty'] as num).toDouble(),
      // Generated column -- always read, never written.
      totalQty: (map['total_qty'] as num).toDouble(),
      fatPercentage:
          map['fat_percentage'] != null ? (map['fat_percentage'] as num).toDouble() : null,
      qualityNote: map['quality_note'] as String?,
      notes: map['notes'] as String?,
      createdBy: map['created_by'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  final String id;
  final String farmId;
  final String animalId;
  final DateTime entryDate;
  final double morningQty;
  final double eveningQty;
  final double afternoonQty;
  final double totalQty;
  final double? fatPercentage;
  final String? qualityNote;
  final String? notes;
  final String? createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;

  static String dateOnly(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  /// Row shape for upsert -- never includes id/total_qty/created_*/updated_at,
  /// which are server-managed or generated.
  static Map<String, dynamic> writeMap({
    required String farmId,
    required String animalId,
    required DateTime entryDate,
    required double morningQty,
    required double eveningQty,
    required double afternoonQty,
    String? notes,
  }) {
    return {
      'farm_id': farmId,
      'animal_id': animalId,
      'entry_date': dateOnly(entryDate),
      'morning_qty': morningQty,
      'evening_qty': eveningQty,
      'afternoon_qty': afternoonQty,
      // Upsert only overwrites keys actually present in the payload -- if
      // notes isn't provided (e.g. from the bulk-entry screen, which never
      // touches it), omit the key entirely so any existing notes on that
      // row survive re-saving the same day's quantities.
      'notes': ?notes,
    };
  }
}
