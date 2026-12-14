class TreatmentFilters {
  const TreatmentFilters({this.animalId, this.recoveryStatus, this.doctorName});

  final String? animalId;
  final String? recoveryStatus;
  final String? doctorName;

  bool get isEmpty => animalId == null && recoveryStatus == null && doctorName == null;
}
