import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../suppliers/presentation/supplier_display.dart';
import '../../domain/worker_balance.dart';
import '../../domain/worker_payment.dart';
import '../providers/worker_providers.dart';
import '../worker_display.dart';

Future<void> showRecordWorkerPaymentSheet(
  BuildContext context, {
  required String workerId,
  required WorkerBalance balance,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => _RecordWorkerPaymentSheet(workerId: workerId, balance: balance),
  );
}

class _RecordWorkerPaymentSheet extends ConsumerStatefulWidget {
  const _RecordWorkerPaymentSheet({required this.workerId, required this.balance});

  final String workerId;
  final WorkerBalance balance;

  @override
  ConsumerState<_RecordWorkerPaymentSheet> createState() => _RecordWorkerPaymentSheetState();
}

class _RecordWorkerPaymentSheetState extends ConsumerState<_RecordWorkerPaymentSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _notes = TextEditingController();
  DateTime _paymentDate = DateTime.now();
  DateTime _forMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
  String _paymentType = 'salary';
  String? _paymentMethod;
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

    if (_paymentType == 'advance') {
      final projected = widget.balance.totalAdvances + amount;
      if (projected > widget.balance.monthlySalary && widget.balance.monthlySalary > 0) {
        final proceed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(AppStrings.advanceExceedsSalaryWarningTitle),
            content: Text(AppStrings.advanceExceedsSalaryWarningBody),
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
    }

    setState(() => _isSaving = true);
    try {
      final repo = ref.read(workerRepositoryProvider);
      final farmId = ref.read(currentProfileProvider).valueOrNull!.farmId;
      await repo.recordPayment(
        WorkerPayment.writeMap(
          workerId: widget.workerId,
          paymentDate: _paymentDate,
          amount: amount,
          paymentType: _paymentType,
          forMonth: _forMonth,
          paymentMethod: _paymentMethod,
          notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
        ),
        farmId,
      );
      ref.invalidate(workerPaymentHistoryProvider(widget.workerId));
      ref.invalidate(workerBalancesProvider);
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
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _paymentType,
                  decoration: InputDecoration(labelText: AppStrings.fieldPaymentType, filled: true, fillColor: AppColors.appBg),
                  items: [
                    for (final t in WorkerDisplay.paymentTypes)
                      DropdownMenuItem(value: t, child: Text(WorkerDisplay.paymentTypeLabel(t))),
                  ],
                  onChanged: (v) => setState(() => _paymentType = v!),
                ),
                const SizedBox(height: 12),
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
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _forMonth,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(DateTime.now().year + 1),
                      locale: const Locale('ur'),
                      initialDatePickerMode: DatePickerMode.year,
                    );
                    if (picked != null) setState(() => _forMonth = DateTime(picked.year, picked.month, 1));
                  },
                  child: InputDecorator(
                    decoration: InputDecoration(labelText: AppStrings.fieldForMonth, filled: true, fillColor: AppColors.appBg),
                    child: Text(DateFormat('MMMM yyyy', 'ur').format(_forMonth), style: AppTextStyles.body),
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
