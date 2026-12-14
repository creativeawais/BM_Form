import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/app_number_format.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/supplier_payment.dart';
import '../../domain/supplier_purchase.dart';
import '../providers/supplier_providers.dart';
import '../supplier_display.dart';

Future<void> showAddPurchaseSheet(
  BuildContext context, {
  String? lockedSupplierId,
  SupplierPurchase? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => _AddPurchaseSheet(lockedSupplierId: lockedSupplierId, existing: existing),
  );
}

class _AddPurchaseSheet extends ConsumerStatefulWidget {
  const _AddPurchaseSheet({this.lockedSupplierId, this.existing});

  final String? lockedSupplierId;
  final SupplierPurchase? existing;

  @override
  ConsumerState<_AddPurchaseSheet> createState() => _AddPurchaseSheetState();
}

class _AddPurchaseSheetState extends ConsumerState<_AddPurchaseSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _itemName;
  late final TextEditingController _bagCount;
  late final TextEditingController _bagWeight;
  late final TextEditingController _pricePerBag;
  late final TextEditingController _paidAmount;
  late final TextEditingController _monthsLasting;
  late final TextEditingController _notes;
  late DateTime _purchaseDate;
  String? _supplierId;
  String? _paymentMethod;
  File? _newReceiptFile;
  String? _existingReceiptUrl;
  bool _isSaving = false;

  bool get _isEditing => widget.existing != null;
  bool get _supplierLocked => widget.lockedSupplierId != null || _isEditing;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _supplierId = widget.lockedSupplierId ?? e?.supplierId;
    _purchaseDate = e?.purchaseDate ?? DateTime.now();
    _itemName = TextEditingController(text: e?.itemName ?? '');
    _bagCount = TextEditingController(text: e != null ? e.bagCount.toString() : '');
    _bagWeight = TextEditingController(text: e != null ? _fmt(e.bagWeightKg) : '50');
    _pricePerBag = TextEditingController(text: e != null ? _fmt(e.pricePerBag) : '');
    _paidAmount = TextEditingController(text: e != null ? _fmt(e.paidAmount) : '0');
    _monthsLasting = TextEditingController(
      text: e?.estimatedMonthsLasting != null ? _fmt(e!.estimatedMonthsLasting!) : '',
    );
    _notes = TextEditingController(text: e?.notes ?? '');
    _existingReceiptUrl = e?.receiptUrl;
    for (final c in [_bagCount, _bagWeight, _pricePerBag, _paidAmount]) {
      c.addListener(() => setState(() {}));
    }
  }

  String _fmt(double v) {
    var s = v.toStringAsFixed(2);
    if (s.contains('.')) {
      s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
    }
    return s;
  }

  @override
  void dispose() {
    _itemName.dispose();
    _bagCount.dispose();
    _bagWeight.dispose();
    _pricePerBag.dispose();
    _paidAmount.dispose();
    _monthsLasting.dispose();
    _notes.dispose();
    super.dispose();
  }

  int get _bags => int.tryParse(_bagCount.text.trim()) ?? 0;
  double get _weight => double.tryParse(_bagWeight.text.trim()) ?? 0;
  double get _price => double.tryParse(_pricePerBag.text.trim()) ?? 0;
  double get _paid => double.tryParse(_paidAmount.text.trim()) ?? 0;
  double get _totalWeight => _bags * _weight;
  double get _totalAmount => _bags * _price;

  Future<void> _pickReceipt() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (picked != null) setState(() => _newReceiptFile = File(picked.path));
  }

  Future<void> _save() async {
    if (_supplierId == null) return;
    if (!_formKey.currentState!.validate()) return;
    if (_paid > _totalAmount) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.paidExceedsTotalError), backgroundColor: AppColors.expenseRed),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final repo = ref.read(supplierRepositoryProvider);
      final farmId = ref.read(currentProfileProvider).valueOrNull!.farmId;

      final writeMap = SupplierPurchase.writeMap(
        supplierId: _supplierId!,
        purchaseDate: _purchaseDate,
        itemName: _itemName.text.trim(),
        bagCount: _bags,
        bagWeightKg: _weight,
        pricePerBag: _price,
        paidAmount: _isEditing ? widget.existing!.paidAmount : _paid,
        totalAmount: _totalAmount,
        receiptUrl: _existingReceiptUrl,
        notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
        estimatedMonthsLasting: double.tryParse(_monthsLasting.text.trim()),
      );

      String purchaseId;
      if (_isEditing) {
        purchaseId = widget.existing!.id;
        await repo.updatePurchase(purchaseId, writeMap);
      } else {
        final created = await repo.createPurchase(writeMap, farmId);
        purchaseId = created.id;
        // Paid at creation time -- mirrored into supplier_payments, since
        // supplier_balances() sums that table, not supplier_purchases.paid_amount.
        if (_paid > 0) {
          await repo.recordPayment(
            SupplierPayment.writeMap(
              supplierId: _supplierId!,
              paymentDate: _purchaseDate,
              amount: _paid,
              purchaseId: purchaseId,
              paymentMethod: _paymentMethod,
            ),
            farmId,
          );
        }
      }

      if (_newReceiptFile != null) {
        final path = await repo.uploadReceipt(farmId: farmId, purchaseId: purchaseId, file: _newReceiptFile!);
        await repo.setReceiptUrl(purchaseId, path);
      }

      ref.invalidate(supplierPurchaseHistoryProvider(_supplierId!));
      ref.invalidate(supplierBalanceProvider(_supplierId!));
      ref.invalidate(suppliersWithBalanceProvider);
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.purchaseSavedSuccess), backgroundColor: AppColors.primaryDarkGreen),
      );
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
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _isEditing ? AppStrings.editPurchaseTitle : AppStrings.addPurchaseTitle,
                  style: AppTextStyles.h2,
                  textAlign: TextAlign.right,
                ),
                const SizedBox(height: 14),
                if (!_supplierLocked)
                  _SupplierPicker(
                    value: _supplierId,
                    onChanged: (id) => setState(() => _supplierId = id),
                  ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _purchaseDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                      locale: const Locale('ur'),
                    );
                    if (picked != null) setState(() => _purchaseDate = picked);
                  },
                  child: InputDecorator(
                    decoration: InputDecoration(labelText: AppStrings.fieldPurchaseDate, filled: true, fillColor: AppColors.appBg),
                    child: Text(
                      '${_purchaseDate.year}-${_purchaseDate.month.toString().padLeft(2, '0')}-${_purchaseDate.day.toString().padLeft(2, '0')}',
                      textDirection: TextDirection.ltr,
                      style: AppTextStyles.body,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _itemName,
                  textAlign: TextAlign.right,
                  decoration: InputDecoration(labelText: AppStrings.fieldItemName, filled: true, fillColor: AppColors.appBg),
                  validator: (v) => (v == null || v.trim().isEmpty) ? AppStrings.fieldRequired : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _bagCount,
                        textAlign: TextAlign.center,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: InputDecoration(labelText: AppStrings.fieldBagCount, filled: true, fillColor: AppColors.appBg),
                        validator: (v) {
                          final n = int.tryParse((v ?? '').trim());
                          if (n == null || n <= 0) return AppStrings.invalidNumber;
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _bagWeight,
                        textAlign: TextAlign.center,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d{0,4}(\.\d{0,2})?'))],
                        decoration: InputDecoration(labelText: AppStrings.fieldBagWeight, filled: true, fillColor: AppColors.appBg),
                        validator: (v) {
                          final n = double.tryParse((v ?? '').trim());
                          if (n == null || n < 0) return AppStrings.negativeValueError;
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _pricePerBag,
                  textAlign: TextAlign.center,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d{0,7}(\.\d{0,2})?'))],
                  decoration: InputDecoration(labelText: AppStrings.fieldPricePerBag, filled: true, fillColor: AppColors.appBg),
                  validator: (v) {
                    final n = double.tryParse((v ?? '').trim());
                    if (n == null || n < 0) return AppStrings.negativeValueError;
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppColors.lightGreenBg, borderRadius: BorderRadius.circular(12)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _LiveRow(label: AppStrings.totalWeight, value: AppNumberFormat.precise(_totalWeight)),
                      _LiveRow(label: AppStrings.totalAmountLabel, value: AppNumberFormat.precise(_totalAmount)),
                      _LiveRow(
                        label: AppStrings.remainingBalance,
                        value: AppNumberFormat.precise(_totalAmount - (_isEditing ? widget.existing!.paidAmount : _paid)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (_isEditing) ...[
                  Text(
                    '${AppStrings.fieldPaidAmount}: ${AppNumberFormat.precise(widget.existing!.paidAmount)}',
                    style: AppTextStyles.body,
                    textAlign: TextAlign.right,
                  ),
                  const SizedBox(height: 4),
                  Text(AppStrings.paidAmountLockedNote, style: AppTextStyles.caption, textAlign: TextAlign.right),
                ] else ...[
                  TextFormField(
                    controller: _paidAmount,
                    textAlign: TextAlign.center,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d{0,7}(\.\d{0,2})?'))],
                    decoration: InputDecoration(labelText: AppStrings.fieldPaidAmount, filled: true, fillColor: AppColors.appBg),
                    validator: (v) {
                      final n = double.tryParse((v ?? '').trim());
                      if (n == null || n < 0) return AppStrings.negativeValueError;
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _paymentMethod,
                    decoration: InputDecoration(labelText: AppStrings.fieldPaymentMethod, filled: true, fillColor: AppColors.appBg),
                    items: [
                      for (final m in SupplierDisplay.paymentMethods)
                        DropdownMenuItem(value: m, child: Text(SupplierDisplay.paymentMethodLabel(m))),
                    ],
                    onChanged: (v) => setState(() => _paymentMethod = v),
                  ),
                ],
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: _pickReceipt,
                  icon: const Icon(Icons.upload_file_outlined),
                  label: Text(
                    _newReceiptFile != null || _existingReceiptUrl != null
                        ? AppStrings.viewReceipt
                        : AppStrings.uploadReceipt,
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _monthsLasting,
                  textAlign: TextAlign.center,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d{0,3}(\.\d{0,1})?'))],
                  decoration: InputDecoration(labelText: AppStrings.fieldMonthsLasting, filled: true, fillColor: AppColors.appBg),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return null;
                    final n = double.tryParse(v.trim());
                    if (n == null || n < 0) return AppStrings.negativeValueError;
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notes,
                  textAlign: TextAlign.right,
                  maxLines: 2,
                  decoration: InputDecoration(labelText: AppStrings.notes, filled: true, fillColor: AppColors.appBg),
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
          ),
        ),
      ),
    );
  }
}

class _LiveRow extends StatelessWidget {
  const _LiveRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Text(value, textDirection: TextDirection.ltr, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
          const Spacer(),
          Text(label, style: AppTextStyles.caption),
        ],
      ),
    );
  }
}

class _SupplierPicker extends ConsumerWidget {
  const _SupplierPicker({required this.value, required this.onChanged});

  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows = ref.watch(suppliersWithBalanceProvider).valueOrNull ?? const [];
    return DropdownButtonFormField<String>(
      initialValue: value,
      decoration: InputDecoration(labelText: AppStrings.fieldSupplier, filled: true, fillColor: AppColors.appBg),
      items: [
        for (final row in rows) DropdownMenuItem(value: row.$1.id, child: Text(row.$1.name)),
      ],
      onChanged: onChanged,
      validator: (v) => v == null ? AppStrings.fieldRequired : null,
    );
  }
}
