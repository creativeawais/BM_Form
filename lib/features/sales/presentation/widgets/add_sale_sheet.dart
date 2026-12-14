import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/app_number_format.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../customers/domain/customer.dart';
import '../../../customers/domain/customer_payment.dart';
import '../../../customers/presentation/providers/customer_providers.dart';
import '../../../milk/presentation/providers/milk_providers.dart';
import '../../../suppliers/presentation/supplier_display.dart';
import '../../domain/milk_sale.dart';
import '../providers/sales_providers.dart';
import '../sale_display.dart';

Future<void> showAddSaleSheet(
  BuildContext context, {
  String? lockedCustomerId,
  MilkSale? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => _AddSaleSheet(lockedCustomerId: lockedCustomerId, existing: existing),
  );
}

class _AddSaleSheet extends ConsumerStatefulWidget {
  const _AddSaleSheet({this.lockedCustomerId, this.existing});

  final String? lockedCustomerId;
  final MilkSale? existing;

  @override
  ConsumerState<_AddSaleSheet> createState() => _AddSaleSheetState();
}

class _AddSaleSheetState extends ConsumerState<_AddSaleSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _quantity;
  late final TextEditingController _pricePerLitre;
  late final TextEditingController _receivedAmount;
  late final TextEditingController _notes;
  late DateTime _saleDate;
  String? _customerId;
  String? _paymentMethod;
  late String _shift;
  bool _isSaving = false;

  bool get _isEditing => widget.existing != null;
  bool get _customerLocked => widget.lockedCustomerId != null || _isEditing;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _customerId = widget.lockedCustomerId ?? e?.customerId;
    _saleDate = e?.saleDate ?? DateTime.now();
    _quantity = TextEditingController(text: e != null ? _fmt(e.quantity) : '');
    _pricePerLitre = TextEditingController(text: e != null ? _fmt(e.pricePerLitre) : '');
    _receivedAmount = TextEditingController(text: e != null ? _fmt(e.receivedAmount) : '0');
    _notes = TextEditingController(text: e?.notes ?? '');
    _paymentMethod = e?.paymentMethod;
    _shift = e?.shift ?? 'morning';
    for (final c in [_quantity, _pricePerLitre, _receivedAmount]) {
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
    _quantity.dispose();
    _pricePerLitre.dispose();
    _receivedAmount.dispose();
    _notes.dispose();
    super.dispose();
  }

  double get _qty => double.tryParse(_quantity.text.trim()) ?? 0;
  double get _price => double.tryParse(_pricePerLitre.text.trim()) ?? 0;
  double get _received => double.tryParse(_receivedAmount.text.trim()) ?? 0;
  double get _total => _qty * _price;

  void _onCustomerChanged(String? id, List<Customer> customers) {
    setState(() {
      _customerId = id;
      if (!_isEditing && _pricePerLitre.text.trim().isEmpty) {
        final customer = customers.where((c) => c.id == id).toList();
        if (customer.isNotEmpty && customer.first.defaultMilkPrice != null) {
          _pricePerLitre.text = _fmt(customer.first.defaultMilkPrice!);
        }
      }
    });
  }

  Future<void> _save() async {
    if (_customerId == null) return;
    if (!_formKey.currentState!.validate()) return;

    // Captured before any await/pop so the SnackBarAction can still
    // navigate after this sheet's own context is gone.
    final router = GoRouter.of(context);

    if (_received > _total) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(AppStrings.receivedExceedsTotalTitle),
          content: Text(AppStrings.receivedExceedsTotalBody),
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
      final repo = ref.read(salesRepositoryProvider);
      final farmId = ref.read(currentProfileProvider).valueOrNull!.farmId;

      final writeMap = MilkSale.writeMap(
        customerId: _customerId!,
        saleDate: _saleDate,
        quantity: _qty,
        pricePerLitre: _price,
        shift: _shift,
        paymentMethod: _paymentMethod,
        notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      );

      if (_isEditing) {
        await repo.update(widget.existing!.id, writeMap);
      } else {
        final created = await repo.create(writeMap, farmId);
        // Mirrors the supplier purchase -> supplier_payments fix: customer
        // balances are summed from customer_payments, not from
        // milk_sales.received_amount directly, so an amount entered here
        // must also land there or "کل وصولی" stays at 0.
        if (_received > 0) {
          await ref.read(customerRepositoryProvider).recordPayment(
            CustomerPayment.writeMap(
              customerId: _customerId!,
              paymentDate: _saleDate,
              amount: _received,
              paymentMethod: _paymentMethod,
              saleId: created.id,
            ),
            farmId,
          );
        }
      }

      ref.invalidate(salesListProvider);
      ref.invalidate(salesRangeAmountsProvider);
      ref.invalidate(customerBalanceProvider(_customerId!));
      ref.invalidate(customerSalesHistoryProvider(_customerId!));
      ref.invalidate(customersWithBalanceProvider);
      ref.invalidate(customerPaymentsProvider(_customerId!));

      // Per-animal profit attribution matches sale_date to milk_entries by
      // day -- a sale on a date with no milk logged silently attributes to
      // no animal, so warn (not block) here since this is the moment the
      // farmer can still do something about it.
      final hasMilkRecord = (await ref.read(milkRepositoryProvider).fetchForDate(farmId: farmId, date: _saleDate)).isNotEmpty;

      if (!mounted) return;
      Navigator.of(context).pop();
      if (!hasMilkRecord) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppStrings.noMilkRecordWarning),
            backgroundColor: AppColors.warningOrange,
            action: SnackBarAction(
              label: AppStrings.milkEntry,
              textColor: AppColors.white,
              onPressed: () => router.push('/milk/add'),
            ),
            duration: const Duration(seconds: 6),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppStrings.saleSavedSuccess), backgroundColor: AppColors.primaryDarkGreen),
        );
      }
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
    final customersAsync = ref.watch(customersWithBalanceProvider);
    final customers = (customersAsync.valueOrNull ?? const []).map((r) => r.$1).toList();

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
                  _isEditing ? AppStrings.editSaleTitle : AppStrings.saleEntry,
                  style: AppTextStyles.h2,
                  textAlign: TextAlign.right,
                ),
                const SizedBox(height: 14),
                if (!_customerLocked)
                  DropdownButtonFormField<String>(
                    initialValue: _customerId,
                    decoration: InputDecoration(labelText: AppStrings.fieldCustomer, filled: true, fillColor: AppColors.appBg),
                    items: [
                      for (final c in customers) DropdownMenuItem(value: c.id, child: Text(c.name)),
                    ],
                    onChanged: (id) => _onCustomerChanged(id, customers),
                    validator: (v) => v == null ? AppStrings.fieldRequired : null,
                  ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _saleDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                      locale: const Locale('ur'),
                    );
                    if (picked != null) setState(() => _saleDate = picked);
                  },
                  child: InputDecorator(
                    decoration: InputDecoration(labelText: AppStrings.fieldDate, filled: true, fillColor: AppColors.appBg),
                    child: Text(
                      '${_saleDate.year}-${_saleDate.month.toString().padLeft(2, '0')}-${_saleDate.day.toString().padLeft(2, '0')}',
                      textDirection: TextDirection.ltr,
                      style: AppTextStyles.body,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _quantity,
                        textAlign: TextAlign.center,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d{0,4}(\.\d{0,2})?'))],
                        decoration: InputDecoration(labelText: AppStrings.fieldQuantityLitres, filled: true, fillColor: AppColors.appBg),
                        validator: (v) {
                          final n = double.tryParse((v ?? '').trim());
                          if (n == null || n <= 0) return AppStrings.invalidNumber;
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _pricePerLitre,
                        textAlign: TextAlign.center,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d{0,6}(\.\d{0,2})?'))],
                        decoration: InputDecoration(labelText: AppStrings.fieldPricePerLitre, filled: true, fillColor: AppColors.appBg),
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
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(AppStrings.fieldShift, style: AppTextStyles.caption),
                ),
                const SizedBox(height: 6),
                SegmentedButton<String>(
                  segments: [
                    for (final s in MilkSale.shifts)
                      ButtonSegment(value: s, label: Text(SaleDisplay.shiftLabel(s))),
                  ],
                  selected: {_shift},
                  onSelectionChanged: (v) => setState(() => _shift = v.first),
                  style: SegmentedButton.styleFrom(selectedBackgroundColor: AppColors.lightGreenBg),
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppColors.lightGreenBg, borderRadius: BorderRadius.circular(12)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _LiveRow(label: AppStrings.totalAmountLabel, value: AppNumberFormat.precise(_total)),
                      _LiveRow(label: AppStrings.remainingBalance, value: AppNumberFormat.precise(_total - _received)),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (_isEditing) ...[
                  Text(
                    '${AppStrings.fieldReceivedAmount}: ${AppNumberFormat.precise(widget.existing!.receivedAmount)}',
                    style: AppTextStyles.body,
                    textAlign: TextAlign.right,
                  ),
                  const SizedBox(height: 4),
                  Text(AppStrings.receivedAmountLockedNote, style: AppTextStyles.caption, textAlign: TextAlign.right),
                ] else
                  TextFormField(
                    controller: _receivedAmount,
                    textAlign: TextAlign.center,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d{0,7}(\.\d{0,2})?'))],
                    decoration: InputDecoration(labelText: AppStrings.fieldReceivedAmount, filled: true, fillColor: AppColors.appBg),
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
