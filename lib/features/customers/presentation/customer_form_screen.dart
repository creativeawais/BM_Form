import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/error_state_view.dart';
import '../../auth/presentation/providers/auth_providers.dart';
import 'providers/customer_providers.dart';

class CustomerFormScreen extends ConsumerStatefulWidget {
  const CustomerFormScreen({this.customerId, super.key});

  final String? customerId;

  @override
  ConsumerState<CustomerFormScreen> createState() => _CustomerFormScreenState();
}

class _CustomerFormScreenState extends ConsumerState<CustomerFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _pricePerLitre = TextEditingController();
  final _dailyQty = TextEditingController();
  final _openingBalance = TextEditingController(text: '0');
  final _notes = TextEditingController();
  bool _isActive = true;
  bool _isSaving = false;
  bool _prefilled = false;

  bool get _isEditing => widget.customerId != null;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    _pricePerLitre.dispose();
    _dailyQty.dispose();
    _openingBalance.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _prefill(dynamic customer) {
    if (_prefilled) return;
    _prefilled = true;
    _name.text = customer.name;
    _phone.text = customer.phone ?? '';
    _address.text = customer.address ?? '';
    _pricePerLitre.text = customer.defaultMilkPrice?.toString() ?? '';
    _dailyQty.text = customer.dailyQty?.toString() ?? '';
    _openingBalance.text = customer.openingBalance.toString();
    _notes.text = customer.notes ?? '';
    _isActive = customer.isActive;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final writeMap = {
      'name': _name.text.trim(),
      'phone': _phone.text.trim().isEmpty ? null : _phone.text.trim(),
      'address': _address.text.trim().isEmpty ? null : _address.text.trim(),
      'default_milk_price': double.tryParse(_pricePerLitre.text.trim()),
      'daily_qty': double.tryParse(_dailyQty.text.trim()),
      'opening_balance': double.tryParse(_openingBalance.text.trim()) ?? 0,
      'notes': _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      'is_active': _isActive,
    };

    try {
      final repo = ref.read(customerRepositoryProvider);
      if (_isEditing) {
        await repo.update(widget.customerId!, writeMap);
        ref.invalidate(customerByIdProvider(widget.customerId!));
      } else {
        final farmId = ref.read(currentProfileProvider).valueOrNull!.farmId;
        await repo.create(writeMap, farmId);
      }
      ref.invalidate(customersWithBalanceProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.customerSavedSuccess), backgroundColor: AppColors.primaryDarkGreen),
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
            decoration: InputDecoration(labelText: AppStrings.fieldCustomerName, filled: true, fillColor: AppColors.white),
            validator: (v) => (v == null || v.trim().isEmpty) ? AppStrings.fieldRequired : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _phone,
            textAlign: TextAlign.right,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(labelText: AppStrings.phone, filled: true, fillColor: AppColors.white),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return null;
              final digits = v.trim().replaceAll(RegExp(r'[\s-]'), '');
              return RegExp(r'^\+?\d{7,15}$').hasMatch(digits) ? null : AppStrings.invalidPhone;
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _address,
            textAlign: TextAlign.right,
            maxLines: 2,
            decoration: InputDecoration(labelText: AppStrings.fieldAddress, filled: true, fillColor: AppColors.white),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _pricePerLitre,
                  textAlign: TextAlign.center,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d{0,6}(\.\d{0,2})?'))],
                  decoration: InputDecoration(labelText: AppStrings.fieldPricePerLitre, filled: true, fillColor: AppColors.white),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _dailyQty,
                  textAlign: TextAlign.center,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d{0,4}(\.\d{0,2})?'))],
                  decoration: InputDecoration(labelText: AppStrings.fieldDailyQty, filled: true, fillColor: AppColors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _openingBalance,
            textAlign: TextAlign.right,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: AppStrings.fieldOpeningBalance, filled: true, fillColor: AppColors.white),
            validator: (v) {
              final n = double.tryParse((v ?? '').trim());
              if (n == null) return AppStrings.invalidNumber;
              if (n < 0) return AppStrings.negativeValueError;
              return null;
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _notes,
            textAlign: TextAlign.right,
            maxLines: 3,
            decoration: InputDecoration(labelText: AppStrings.notes, filled: true, fillColor: AppColors.white),
          ),
          const SizedBox(height: 10),
          SwitchListTile(
            value: _isActive,
            onChanged: (v) => setState(() => _isActive = v),
            activeThumbColor: AppColors.primaryGreen,
            title: Text(AppStrings.active, style: AppTextStyles.body, textAlign: TextAlign.right),
            contentPadding: EdgeInsets.zero,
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
      appBar: AppBar(title: Text(_isEditing ? AppStrings.editCustomerTitle : AppStrings.addCustomerTitle)),
      body: !_isEditing
          ? body
          : ref.watch(customerByIdProvider(widget.customerId!)).when(
                data: (customer) {
                  _prefill(customer);
                  return body;
                },
                loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primaryGreen)),
                error: (_, _) => ErrorStateView(onRetry: () => ref.invalidate(customerByIdProvider(widget.customerId!))),
              ),
    );
  }
}
