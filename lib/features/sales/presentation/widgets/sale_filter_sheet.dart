import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../customers/presentation/providers/customer_providers.dart';
import '../../../suppliers/presentation/supplier_display.dart';
import '../../domain/milk_sale_filters.dart';
import '../providers/sales_providers.dart';
import '../sale_display.dart';

Future<void> showSaleFilterSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => const _SaleFilterSheet(),
  );
}

class _SaleFilterSheet extends ConsumerStatefulWidget {
  const _SaleFilterSheet();

  @override
  ConsumerState<_SaleFilterSheet> createState() => _SaleFilterSheetState();
}

class _SaleFilterSheetState extends ConsumerState<_SaleFilterSheet> {
  late String? _customerId;
  late String? _paymentStatus;
  late String? _paymentMethod;

  @override
  void initState() {
    super.initState();
    final f = ref.read(salesFiltersProvider);
    _customerId = f.customerId;
    _paymentStatus = f.paymentStatus;
    _paymentMethod = f.paymentMethod;
  }

  void _apply() {
    ref.read(salesFiltersProvider.notifier).state = MilkSaleFilters(
      customerId: _customerId,
      paymentStatus: _paymentStatus,
      paymentMethod: _paymentMethod,
    );
    Navigator.of(context).pop();
  }

  void _clear() {
    ref.read(salesFiltersProvider.notifier).state = const MilkSaleFilters();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final customerRows = ref.watch(customersWithBalanceProvider).valueOrNull ?? const [];

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(AppStrings.filterTitle, style: AppTextStyles.h2, textAlign: TextAlign.right),
              const SizedBox(height: 14),
              DropdownButtonFormField<String?>(
                initialValue: _customerId,
                decoration: InputDecoration(labelText: AppStrings.fieldCustomer, filled: true, fillColor: AppColors.appBg),
                items: [
                  DropdownMenuItem(value: null, child: Text(AppStrings.filterAny)),
                  for (final row in customerRows) DropdownMenuItem(value: row.$1.id, child: Text(row.$1.name)),
                ],
                onChanged: (v) => setState(() => _customerId = v),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String?>(
                initialValue: _paymentStatus,
                decoration: InputDecoration(labelText: AppStrings.filterPaymentStatus, filled: true, fillColor: AppColors.appBg),
                items: [
                  DropdownMenuItem(value: null, child: Text(AppStrings.filterAny)),
                  for (final s in SaleDisplay.paymentStatuses)
                    DropdownMenuItem(value: s, child: Text(SaleDisplay.paymentStatusLabel(s))),
                ],
                onChanged: (v) => setState(() => _paymentStatus = v),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String?>(
                initialValue: _paymentMethod,
                decoration: InputDecoration(labelText: AppStrings.fieldPaymentMethod, filled: true, fillColor: AppColors.appBg),
                items: [
                  DropdownMenuItem(value: null, child: Text(AppStrings.filterAny)),
                  for (final m in SupplierDisplay.paymentMethods)
                    DropdownMenuItem(value: m, child: Text(SupplierDisplay.paymentMethodLabel(m))),
                ],
                onChanged: (v) => setState(() => _paymentMethod = v),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(child: OutlinedButton(onPressed: _clear, child: Text(AppStrings.clearFilters))),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: AppColors.primaryGreen),
                      onPressed: _apply,
                      child: Text(AppStrings.applyFilters),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
