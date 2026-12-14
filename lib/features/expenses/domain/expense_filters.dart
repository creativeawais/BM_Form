class ExpenseFilters {
  const ExpenseFilters({
    this.categoryId,
    this.animalId,
    this.paymentMethod,
    this.minAmount,
    this.maxAmount,
  });

  final String? categoryId;
  final String? animalId;
  final String? paymentMethod;
  final double? minAmount;
  final double? maxAmount;

  bool get isEmpty =>
      categoryId == null &&
      animalId == null &&
      paymentMethod == null &&
      minAmount == null &&
      maxAmount == null;

  ExpenseFilters copyWith({
    String? categoryId,
    bool clearCategoryId = false,
    String? animalId,
    bool clearAnimalId = false,
    String? paymentMethod,
    bool clearPaymentMethod = false,
    double? minAmount,
    bool clearMinAmount = false,
    double? maxAmount,
    bool clearMaxAmount = false,
  }) {
    return ExpenseFilters(
      categoryId: clearCategoryId ? null : (categoryId ?? this.categoryId),
      animalId: clearAnimalId ? null : (animalId ?? this.animalId),
      paymentMethod: clearPaymentMethod ? null : (paymentMethod ?? this.paymentMethod),
      minAmount: clearMinAmount ? null : (minAmount ?? this.minAmount),
      maxAmount: clearMaxAmount ? null : (maxAmount ?? this.maxAmount),
    );
  }
}
