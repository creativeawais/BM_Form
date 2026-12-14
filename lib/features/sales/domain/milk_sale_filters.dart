class MilkSaleFilters {
  const MilkSaleFilters({
    this.customerId,
    this.paymentStatus,
    this.paymentMethod,
  });

  final String? customerId;
  final String? paymentStatus;
  final String? paymentMethod;

  bool get isEmpty => customerId == null && paymentStatus == null && paymentMethod == null;
}
