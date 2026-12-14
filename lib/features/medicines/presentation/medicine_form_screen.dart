import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/error_state_view.dart';
import '../../auth/presentation/providers/auth_providers.dart';
import 'providers/medicine_providers.dart';

class MedicineFormScreen extends ConsumerStatefulWidget {
  const MedicineFormScreen({this.medicineId, super.key});

  final String? medicineId;

  @override
  ConsumerState<MedicineFormScreen> createState() => _MedicineFormScreenState();
}

class _MedicineFormScreenState extends ConsumerState<MedicineFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _type = TextEditingController();
  final _manufacturer = TextEditingController();
  final _unit = TextEditingController();
  final _currentStock = TextEditingController(text: '0');
  final _minStock = TextEditingController(text: '0');
  final _purchasePrice = TextEditingController();
  final _supplier = TextEditingController();
  final _instructions = TextEditingController();
  final _notes = TextEditingController();
  DateTime? _expiryDate;
  bool _isSaving = false;
  bool _prefilled = false;

  bool get _isEditing => widget.medicineId != null;

  @override
  void dispose() {
    _name.dispose();
    _type.dispose();
    _manufacturer.dispose();
    _unit.dispose();
    _currentStock.dispose();
    _minStock.dispose();
    _purchasePrice.dispose();
    _supplier.dispose();
    _instructions.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _prefill(dynamic medicine) {
    if (_prefilled) return;
    _prefilled = true;
    _name.text = medicine.name;
    _type.text = medicine.medicineType ?? '';
    _manufacturer.text = medicine.manufacturer ?? '';
    _unit.text = medicine.unit;
    _currentStock.text = medicine.currentStock.toString();
    _minStock.text = medicine.minStockLevel.toString();
    _purchasePrice.text = medicine.purchasePrice?.toString() ?? '';
    _supplier.text = medicine.supplier ?? '';
    _instructions.text = medicine.instructions ?? '';
    _notes.text = medicine.notes ?? '';
    _expiryDate = medicine.expiryDate;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final writeMap = {
      'name': _name.text.trim(),
      'medicine_type': _type.text.trim().isEmpty ? null : _type.text.trim(),
      'manufacturer': _manufacturer.text.trim().isEmpty ? null : _manufacturer.text.trim(),
      'unit': _unit.text.trim(),
      'current_stock': double.tryParse(_currentStock.text.trim()) ?? 0,
      'min_stock_level': double.tryParse(_minStock.text.trim()) ?? 0,
      'purchase_price': double.tryParse(_purchasePrice.text.trim()),
      'expiry_date': _expiryDate != null
          ? '${_expiryDate!.year}-${_expiryDate!.month.toString().padLeft(2, '0')}-${_expiryDate!.day.toString().padLeft(2, '0')}'
          : null,
      'supplier': _supplier.text.trim().isEmpty ? null : _supplier.text.trim(),
      'instructions': _instructions.text.trim().isEmpty ? null : _instructions.text.trim(),
      'notes': _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      'is_active': true,
    };

    try {
      final repo = ref.read(medicineRepositoryProvider);
      if (_isEditing) {
        await repo.update(widget.medicineId!, writeMap);
        ref.invalidate(medicineByIdProvider(widget.medicineId!));
      } else {
        final farmId = ref.read(currentProfileProvider).valueOrNull!.farmId;
        await repo.create(writeMap, farmId);
      }
      ref.invalidate(medicinesProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.medicineSavedSuccess), backgroundColor: AppColors.primaryDarkGreen),
      );
      context.pop();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.genericError), backgroundColor: AppColors.expenseRed),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final body = Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextFormField(
            controller: _name,
            textAlign: TextAlign.right,
            decoration: InputDecoration(labelText: AppStrings.fieldMedicineName, filled: true, fillColor: AppColors.white),
            validator: (v) => (v == null || v.trim().isEmpty) ? AppStrings.fieldRequired : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _type,
            textAlign: TextAlign.right,
            decoration: InputDecoration(labelText: AppStrings.fieldMedicineType, filled: true, fillColor: AppColors.white),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _manufacturer,
            textAlign: TextAlign.right,
            decoration: InputDecoration(labelText: AppStrings.fieldManufacturer, filled: true, fillColor: AppColors.white),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _unit,
            textAlign: TextAlign.right,
            decoration: InputDecoration(labelText: AppStrings.fieldUnit, filled: true, fillColor: AppColors.white),
            validator: (v) => (v == null || v.trim().isEmpty) ? AppStrings.fieldRequired : null,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _currentStock,
                  textAlign: TextAlign.center,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d{0,6}(\.\d{0,2})?'))],
                  decoration: InputDecoration(labelText: AppStrings.fieldCurrentStock, filled: true, fillColor: AppColors.white),
                  validator: (v) {
                    final n = double.tryParse((v ?? '').trim());
                    if (n == null || n < 0) return AppStrings.negativeValueError;
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _minStock,
                  textAlign: TextAlign.center,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d{0,6}(\.\d{0,2})?'))],
                  decoration: InputDecoration(labelText: AppStrings.fieldMinStock, filled: true, fillColor: AppColors.white),
                  validator: (v) {
                    final n = double.tryParse((v ?? '').trim());
                    if (n == null || n < 0) return AppStrings.negativeValueError;
                    return null;
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _purchasePrice,
            textAlign: TextAlign.right,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d{0,8}(\.\d{0,2})?'))],
            decoration: InputDecoration(labelText: AppStrings.fieldPurchasePrice, filled: true, fillColor: AppColors.white),
          ),
          const SizedBox(height: 14),
          InkWell(
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _expiryDate ?? DateTime.now(),
                firstDate: DateTime(2020),
                lastDate: DateTime(DateTime.now().year + 10),
                locale: const Locale('ur'),
              );
              if (picked != null) setState(() => _expiryDate = picked);
            },
            child: InputDecorator(
              decoration: InputDecoration(labelText: AppStrings.fieldExpiryDate, filled: true, fillColor: AppColors.white),
              child: Text(
                _expiryDate != null
                    ? '${_expiryDate!.year}-${_expiryDate!.month.toString().padLeft(2, '0')}-${_expiryDate!.day.toString().padLeft(2, '0')}'
                    : AppStrings.selectDate,
                textDirection: TextDirection.ltr,
                style: AppTextStyles.body,
              ),
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _supplier,
            textAlign: TextAlign.right,
            decoration: InputDecoration(labelText: AppStrings.fieldSupplier, filled: true, fillColor: AppColors.white),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _instructions,
            textAlign: TextAlign.right,
            maxLines: 2,
            decoration: InputDecoration(labelText: AppStrings.fieldInstructions, filled: true, fillColor: AppColors.white),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _notes,
            textAlign: TextAlign.right,
            maxLines: 2,
            decoration: InputDecoration(labelText: AppStrings.notes, filled: true, fillColor: AppColors.white),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: _isSaving ? null : _save,
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryGreen),
              child: _isSaving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.white),
                    )
                  : Text(AppStrings.save, style: AppTextStyles.button),
            ),
          ),
        ],
      ),
    );

    return Scaffold(
      backgroundColor: AppColors.appBg,
      appBar: AppBar(title: Text(_isEditing ? AppStrings.editMedicineTitle : AppStrings.addMedicineTitle)),
      body: !_isEditing
          ? body
          : ref.watch(medicineByIdProvider(widget.medicineId!)).when(
                data: (medicine) {
                  _prefill(medicine);
                  return body;
                },
                loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primaryGreen)),
                error: (_, _) => ErrorStateView(onRetry: () => ref.invalidate(medicineByIdProvider(widget.medicineId!))),
              ),
    );
  }
}
