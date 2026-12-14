import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/app_number_format.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/supplier_payment.dart';
import '../providers/supplier_providers.dart';
import '../supplier_display.dart';

Future<void> showRecordPaymentSheet(
  BuildContext context, {
  required String supplierId,
  required double outstandingBalance,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => _RecordPaymentSheet(supplierId: supplierId, outstandingBalance: outstandingBalance),
  );
}

class _RecordPaymentSheet extends ConsumerStatefulWidget {
  const _RecordPaymentSheet({required this.supplierId, required this.outstandingBalance});

  final String supplierId;
  final double outstandingBalance;

  @override
  ConsumerState<_RecordPaymentSheet> createState() => _RecordPaymentSheetState();
}

class _RecordPaymentSheetState extends ConsumerState<_RecordPaymentSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _notes = TextEditingController();
  DateTime _paymentDate = DateTime.now();
  String? _paymentMethod;
  String? _purchaseId;
  bool _isSaving = false;

  @override
  void dispose() {
    _amount.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final amount = double.parse(_amount.text.trim());

    if (amount > widget.outstandingBalance && widget.outstandingBalance > 0) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(AppStrings.paymentExceedsBalanceWarningTitle),
          content: Text(AppStrings.paymentExceedsBalanceWarningBody),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(AppStrings.cancel)),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.warningOrange),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(AppStrings.continueAnyway),
            ),
          ],
        ),
      );
      if (proceed != true) return;
    }

    setState(() => _isSaving = true);
    try {
      final repo = ref.read(supplierRepositoryProvider);
      final farmId = ref.read(currentProfileProvider).valueOrNull!.farmId;
      await repo.recordPayment(
        SupplierPayment.writeMap(
          supplierId: widget.supplierId,
          paymentDate: _paymentDate,
          amount: amount,
          purchaseId: _purchaseId,
          paymentMethod: _paymentMethod,
          notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
        ),
        farmId,
      );
      ref.invalidate(supplierPaymentsProvider(widget.supplierId));
      ref.invalidate(supplierBalanceProvider(widget.supplierId));
      ref.invalidate(suppliersWithBalanceProvider);
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.paymentSavedSuccess), backgroundColor: AppColors.primaryDarkGreen),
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
    final purchaseHistory = ref.watch(supplierPurchaseHistoryProvider(widget.supplierId));

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(AppStrings.recordPayment, style: AppTextStyles.h2, textAlign: TextAlign.right),
                const SizedBox(height: 4),
                Text(
                  '${AppStrings.remainingBalance}: ${AppNumberFormat.precise(widget.outstandingBalance)}',
                  style: AppTextStyles.caption,
                  textAlign: TextAlign.right,
                  textDirection: TextDirection.ltr,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _amount,
                  textAlign: TextAlign.center,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d{0,8}(\.\d{0,2})?'))],
                  decoration: InputDecoration(labelText: AppStrings.fieldAmount, filled: true, fillColor: AppColors.appBg),
                  validator: (v) {
                    final n = double.tryParse((v ?? '').trim());
                    if (n == null || n <= 0) return AppStrings.invalidNumber;
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _paymentDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                      locale: const Locale('ur'),
                    );
                    if (picked != null) setState(() => _paymentDate = picked);
                  },
                  child: InputDecorator(
                    decoration: InputDecoration(labelText: AppStrings.fieldDate, filled: true, fillColor: AppColors.appBg),
                    child: Text(
                      '${_paymentDate.year}-${_paymentDate.month.toString().padLeft(2, '0')}-${_paymentDate.day.toString().padLeft(2, '0')}',
                      textDirection: TextDirection.ltr,
                      style: AppTextStyles.body,
                    ),
                  ),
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
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  initialValue: _purchaseId,
                  decoration: InputDecoration(labelText: AppStrings.linkToPurchaseOptional, filled: true, fillColor: AppColors.appBg),
                  items: [
                    DropdownMenuItem(value: null, child: Text(AppStrings.noneOption)),
                    for (final p in purchaseHistory.items)
                      DropdownMenuItem(
                        value: p.id,
                        child: Text('${p.itemName} — ${AppNumberFormat.precise(p.totalAmount)}'),
                      ),
                  ],
                  onChanged: (v) => setState(() => _purchaseId = v),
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
