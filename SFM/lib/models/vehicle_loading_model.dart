class VehicleLoadingEntry {
  const VehicleLoadingEntry({
    required this.date,
    required this.vehicleNumber,
    required this.amounts,
  });

  final String date;
  final String vehicleNumber;
  final Map<String, double> amounts;

  double get rowTotal => amounts.values.fold(0, (sum, amount) => sum + amount);

  VehicleLoadingEntry copyWith({
    String? date,
    String? vehicleNumber,
    Map<String, double>? amounts,
  }) {
    return VehicleLoadingEntry(
      date: date ?? this.date,
      vehicleNumber: vehicleNumber ?? this.vehicleNumber,
      amounts: amounts ?? this.amounts,
    );
  }
}
