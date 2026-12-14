class TreatmentMedicine {
  const TreatmentMedicine({
    required this.id,
    required this.farmId,
    required this.treatmentId,
    required this.medicineId,
    required this.quantityUsed,
    required this.cost,
    this.medicineName,
  });

  factory TreatmentMedicine.fromMap(Map<String, dynamic> map) {
    // medicineName is populated only when the caller embeds medicines(name)
    // via PostgREST -- absent on the plain treatment_medicines table.
    final medicineJoin = map['medicines'];
    return TreatmentMedicine(
      id: map['id'] as String,
      farmId: map['farm_id'] as String,
      treatmentId: map['treatment_id'] as String,
      medicineId: map['medicine_id'] as String,
      quantityUsed: (map['quantity_used'] as num).toDouble(),
      cost: (map['cost'] as num).toDouble(),
      medicineName: medicineJoin is Map ? medicineJoin['name'] as String? : null,
    );
  }

  final String id;
  final String farmId;
  final String treatmentId;
  final String medicineId;
  final double quantityUsed;
  final double cost;
  final String? medicineName;

  static Map<String, dynamic> writeMap({
    required String treatmentId,
    required String medicineId,
    required double quantityUsed,
    required double cost,
  }) {
    return {
      'treatment_id': treatmentId,
      'medicine_id': medicineId,
      'quantity_used': quantityUsed,
      'cost': cost,
    };
  }
}
