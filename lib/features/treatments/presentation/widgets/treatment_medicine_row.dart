import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../medicines/domain/medicine.dart';

class TreatmentMedicineRowControllers {
  TreatmentMedicineRowControllers({this.medicineId, String quantityText = '', String costText = ''})
      : quantity = TextEditingController(text: quantityText),
        cost = TextEditingController(text: costText);

  String? medicineId;
  final TextEditingController quantity;
  final TextEditingController cost;

  double get quantityVal => double.tryParse(quantity.text.trim()) ?? 0;
  double get costVal => double.tryParse(cost.text.trim()) ?? 0;
  bool get isValid => medicineId != null && quantityVal > 0;

  void dispose() {
    quantity.dispose();
    cost.dispose();
  }
}

class TreatmentMedicineRow extends StatelessWidget {
  const TreatmentMedicineRow({
    required this.controllers,
    required this.medicines,
    required this.onChanged,
    required this.onRemove,
    super.key,
  });

  final TreatmentMedicineRowControllers controllers;
  final List<Medicine> medicines;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: controllers.medicineId,
                    decoration: InputDecoration(labelText: AppStrings.fieldMedicineName, isDense: true, filled: true, fillColor: AppColors.appBg),
                    items: [
                      for (final m in medicines) DropdownMenuItem(value: m.id, child: Text(m.name)),
                    ],
                    onChanged: (v) {
                      controllers.medicineId = v;
                      onChanged();
                    },
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, color: AppColors.expenseRed, size: 20),
                  onPressed: onRemove,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controllers.quantity,
                    onChanged: (_) => onChanged(),
                    textAlign: TextAlign.center,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d{0,6}(\.\d{0,2})?'))],
                    decoration: InputDecoration(labelText: AppStrings.fieldQuantityUsed, isDense: true, filled: true, fillColor: AppColors.appBg),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: controllers.cost,
                    onChanged: (_) => onChanged(),
                    textAlign: TextAlign.center,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d{0,8}(\.\d{0,2})?'))],
                    decoration: InputDecoration(labelText: AppStrings.fieldAmount, isDense: true, filled: true, fillColor: AppColors.appBg),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
