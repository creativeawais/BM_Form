import 'milk_entry.dart';

/// A single farm-wide milk total for a day/time-slot, not attributed to any
/// specific animal -- for farmers who milk into one container and don't want
/// to split the number per cow. Lives in its own table (not a nullable
/// animal_id on MilkEntry) so per-animal reports/rankings never need to
/// filter it out.
class MilkCollectiveEntry {
  const MilkCollectiveEntry({
    required this.id,
    required this.farmId,
    required this.entryDate,
    required this.morningQty,
    required this.eveningQty,
    required this.afternoonQty,
    required this.totalQty,
    required this.createdAt,
    required this.updatedAt,
    this.notes,
    this.createdBy,
  });

  factory MilkCollectiveEntry.fromMap(Map<String, dynamic> map) {
    return MilkCollectiveEntry(
      id: map['id'] as String,
      farmId: map['farm_id'] as String,
      entryDate: DateTime.parse(map['entry_date'] as String),
      morningQty: (map['morning_qty'] as num).toDouble(),
      eveningQty: (map['evening_qty'] as num).toDouble(),
      afternoonQty: (map['afternoon_qty'] as num).toDouble(),
      totalQty: (map['total_qty'] as num).toDouble(),
      notes: map['notes'] as String?,
      createdBy: map['created_by'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  final String id;
  final String farmId;
  final DateTime entryDate;
  final double morningQty;
  final double eveningQty;
  final double afternoonQty;
  final double totalQty;
  final String? notes;
  final String? createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;

  static Map<String, dynamic> writeMap({
    required String farmId,
    required DateTime entryDate,
    required double morningQty,
    required double eveningQty,
    required double afternoonQty,
  }) {
    return {
      'farm_id': farmId,
      'entry_date': MilkEntry.dateOnly(entryDate),
      'morning_qty': morningQty,
      'evening_qty': eveningQty,
      'afternoon_qty': afternoonQty,
    };
  }
}
