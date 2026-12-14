import 'treatment_medicine.dart';

class Treatment {
  const Treatment({
    required this.id,
    required this.farmId,
    required this.animalId,
    required this.treatmentDate,
    required this.recoveryStatus,
    required this.createdAt,
    required this.updatedAt,
    this.problem,
    this.symptoms,
    this.diagnosis,
    this.doctorName,
    this.treatmentDetails,
    this.dose,
    this.treatmentCost = 0,
    this.doctorFee = 0,
    this.nextDoseDate,
    this.followupDate,
    this.attachmentUrl,
    this.notes,
    this.createdBy,
    this.medicines = const [],
  });

  factory Treatment.fromMap(Map<String, dynamic> map) {
    final tmRaw = map['treatment_medicines'] as List?;
    final medicines = (tmRaw ?? const [])
        .map((row) => TreatmentMedicine.fromMap(row as Map<String, dynamic>))
        .toList();
    return Treatment(
      id: map['id'] as String,
      farmId: map['farm_id'] as String,
      animalId: map['animal_id'] as String,
      treatmentDate: DateTime.parse(map['treatment_date'] as String),
      problem: map['problem'] as String?,
      symptoms: map['symptoms'] as String?,
      diagnosis: map['diagnosis'] as String?,
      doctorName: map['doctor_name'] as String?,
      treatmentDetails: map['treatment_details'] as String?,
      dose: map['dose'] as String?,
      treatmentCost: map['treatment_cost'] != null ? (map['treatment_cost'] as num).toDouble() : 0,
      doctorFee: map['doctor_fee'] != null ? (map['doctor_fee'] as num).toDouble() : 0,
      nextDoseDate: map['next_dose_date'] != null ? DateTime.parse(map['next_dose_date'] as String) : null,
      followupDate: map['followup_date'] != null ? DateTime.parse(map['followup_date'] as String) : null,
      recoveryStatus: map['recovery_status'] as String,
      attachmentUrl: map['attachment_url'] as String?,
      notes: map['notes'] as String?,
      createdBy: map['created_by'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
      medicines: medicines,
    );
  }

  final String id;
  final String farmId;
  final String animalId;
  final DateTime treatmentDate;
  final String? problem;
  final String? symptoms;
  final String? diagnosis;
  final String? doctorName;
  final String? treatmentDetails;
  final String? dose;
  final double treatmentCost;
  final double doctorFee;
  final DateTime? nextDoseDate;
  final DateTime? followupDate;
  final String recoveryStatus;
  final String? attachmentUrl;
  final String? notes;
  final String? createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<TreatmentMedicine> medicines;

  double get medicinesCost => medicines.fold(0.0, (sum, m) => sum + m.cost);
  double get totalCost => treatmentCost + doctorFee + medicinesCost;

  static String dateOnly(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// farm_id/id/created_*/updated_at are server-managed.
  static Map<String, dynamic> writeMap({
    required String animalId,
    required DateTime treatmentDate,
    required String recoveryStatus,
    String? problem,
    String? symptoms,
    String? diagnosis,
    String? doctorName,
    String? treatmentDetails,
    String? dose,
    required double treatmentCost,
    required double doctorFee,
    DateTime? nextDoseDate,
    DateTime? followupDate,
    String? attachmentUrl,
    String? notes,
  }) {
    return {
      'animal_id': animalId,
      'treatment_date': dateOnly(treatmentDate),
      'problem': problem,
      'symptoms': symptoms,
      'diagnosis': diagnosis,
      'doctor_name': doctorName,
      'treatment_details': treatmentDetails,
      'dose': dose,
      'treatment_cost': treatmentCost,
      'doctor_fee': doctorFee,
      'next_dose_date': nextDoseDate != null ? dateOnly(nextDoseDate) : null,
      'followup_date': followupDate != null ? dateOnly(followupDate) : null,
      'recovery_status': recoveryStatus,
      'attachment_url': attachmentUrl,
      'notes': notes,
    };
  }
}
