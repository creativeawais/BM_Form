class Vaccination {
  const Vaccination({
    required this.id,
    required this.farmId,
    required this.animalId,
    required this.vaccineName,
    required this.vaccinationDate,
    required this.createdAt,
    this.nextVaccinationDate,
    this.dose,
    this.doctorName,
    this.cost = 0,
    this.notes,
    this.createdBy,
  });

  factory Vaccination.fromMap(Map<String, dynamic> map) {
    return Vaccination(
      id: map['id'] as String,
      farmId: map['farm_id'] as String,
      animalId: map['animal_id'] as String,
      vaccineName: map['vaccine_name'] as String,
      vaccinationDate: DateTime.parse(map['vaccination_date'] as String),
      nextVaccinationDate:
          map['next_vaccination_date'] != null ? DateTime.parse(map['next_vaccination_date'] as String) : null,
      dose: map['dose'] as String?,
      doctorName: map['doctor_name'] as String?,
      cost: map['cost'] != null ? (map['cost'] as num).toDouble() : 0,
      notes: map['notes'] as String?,
      createdBy: map['created_by'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  final String id;
  final String farmId;
  final String animalId;
  final String vaccineName;
  final DateTime vaccinationDate;
  final DateTime? nextVaccinationDate;
  final String? dose;
  final String? doctorName;
  final double cost;
  final String? notes;
  final String? createdBy;
  final DateTime createdAt;

  static String dateOnly(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static Map<String, dynamic> writeMap({
    required String animalId,
    required String vaccineName,
    required DateTime vaccinationDate,
    DateTime? nextVaccinationDate,
    String? dose,
    String? doctorName,
    required double cost,
    String? notes,
  }) {
    return {
      'animal_id': animalId,
      'vaccine_name': vaccineName,
      'vaccination_date': dateOnly(vaccinationDate),
      'next_vaccination_date': nextVaccinationDate != null ? dateOnly(nextVaccinationDate) : null,
      'dose': dose,
      'doctor_name': doctorName,
      'cost': cost,
      'notes': notes,
    };
  }
}
