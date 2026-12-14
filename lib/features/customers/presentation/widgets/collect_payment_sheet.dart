import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/app_number_format.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../suppliers/presentation/supplier_display.dart';
import '../../../sales/presentation/providers/sales_providers.dart';
import '../../domain/customer_payment.dart';
import '../providers/customer_providers.dart';

// Handles both create (existing == null) and edit (existing != null) --
// mirrors add_sale_sheet's single-sheet-for-both pattern. Editing/deleting a
// payment is always safe: recalc_sale_received()/recalc_sale_status()
// recompute the linked sale's received_amount and every downstream balance
// live, server-side.
Future<void> showCollectPaymentSheet(
  BuildContext context, {
  required String customerId,
  required double outstandingBalance,
  CustomerPayment? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => _CollectPaymentSheet(
      customerId: customerId,
      outstandingBalance: outstandingBalance,
      existing: existing,
    ),
  );
}

class _CollectPaymentSheet extends ConsumerStatefulWidget {
  const _CollectPaymentSheet({
    required this.customerId,
    required this.outstandingBalance,
    this.existing,
  });

  final String customerId;
  final double outstandingBalance;
  final CustomerPayment? existing;

  @override
  ConsumerState<_CollectPaymentSheet> createState() => _CollectPaymentSheetState();
}

class _CollectPaymentSheetState extends ConsumerState<_CollectPaymentSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amount;
  late final TextEditingController _notes;
  late DateTime _paymentDate;
  String? _paymentMethod;
  bool _isSaving = false;

  bool get _isEditing => widget.existing != null;

  String _fmt(double v) {
    var s = v.toStringAsFixed(2);
    if (s.contains('.')) {
      s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
    }
    return s;
  }

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _amount = TextEditingController(text: e != null ? _fmt(e.amount) : '');
    _notes = TextEditingController(text: e?.notes ?? '');
    _paymentDate = e?.paymentDate ?? DateTime.now();
    _paymentMethod = e?.paymentMethod;
  }

  @override
  void dispose() {
    _amount.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final amount = double.parse(_amount.text.trim());

    // The balance already reflects this payment's OLD amount on edit, so
    // compare against balance-plus-old-amount to avoid a false warning when
    // simply re-saving the same (or a slightly higher) amount.
    final effectiveOutstanding = widget.outstandingBalance + (widget.existing?.amount ?? 0);
    if (amount > effectiveOutstanding && effectiveOutstanding > 0) {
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
      final repo = ref.read(customerRepositoryProvider);
      if (_isEditing) {
        await repo.updatePayment(
          widget.existing!.id,
          {
            'payment_date': CustomerPayment.dateOnly(_paymentDate),
            'amount': amount,
            'payment_method': _paymentMethod,
            'notes': _notes.text.trim().isEmpty ? null : _notes.text.trim(),
          },
        );
      } else {
        final farmId = ref.read(currentProfileProvider).valueOrNull!.farmId;
        await repo.recordPayment(
          CustomerPayment.writeMap(
            customerId: widget.customerId,
            paymentDate: _paymentDate,
            amount: amount,
            paymentMethod: _paymentMethod,
            notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
          ),
          farmId,
        );
      }
      _invalidateAfterChange();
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

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppStrings.deletePaymentConfirmTitle),
        content: Text(AppStrings.deletePaymentConfirmBody),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(AppStrings.no)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.expenseRed),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(AppStrings.yes),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _isSaving = true);
    try {
      await ref.read(customerRepositoryProvider).deletePayment(widget.existing!.id);
      _invalidateAfterChange();
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.paymentDeleted), backgroundColor: AppColors.primaryDarkGreen),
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

  void _invalidateAfterChange() {
    ref.invalidate(customerPaymentsProvider(widget.customerId));
    ref.invalidate(customerBalanceProvider(widget.customerId));
    ref.invalidate(customersWithBalanceProvider);
    // A payment linked to a sale changes that sale's received_amount via the
    // recalc_sale_received() trigger -- the sales history/list must refetch
    // to show the updated status badge.
    ref.invalidate(customerSalesHistoryProvider(widget.customerId));
    ref.invalidate(salesListProvider);
    ref.invalidate(salesRangeAmountsProvider);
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
                  _isEditing ? AppStrings.editPaymentTitle : AppStrings.collectPayment,
                  style: AppTextStyles.h2,
                  textAlign: TextAlign.right,
                ),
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
                TextFormField(
                  controller: _notes,
                  textAlign: TextAlign.right,
                  maxLines: 2,
                  decoration: InputDecoration(labelText: AppStrings.notes, filled: true, fillColor: AppColors.appBg),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    if (_isEditing) ...[
                      SizedBox(
                        height: 52,
                        child: OutlinedButton(
                          onPressed: _isSaving ? null : _delete,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.expenseRed,
                            side: const BorderSide(color: AppColors.expenseRed),
                          ),
                          child: const Icon(Icons.delete_outline),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: SizedBox(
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
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
