import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../feed/presentation/providers/feed_providers.dart';
import '../../../suppliers/presentation/supplier_display.dart';
import '../../domain/expense_filters.dart';
import '../providers/expense_providers.dart';

Future<void> showExpenseFilterSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => const _ExpenseFilterSheet(),
  );
}

class _ExpenseFilterSheet extends ConsumerStatefulWidget {
  const _ExpenseFilterSheet();

  @override
  ConsumerState<_ExpenseFilterSheet> createState() => _ExpenseFilterSheetState();
}

class _ExpenseFilterSheetState extends ConsumerState<_ExpenseFilterSheet> {
  late String? _categoryId;
  late String? _animalId;
  late String? _paymentMethod;
  late final TextEditingController _minAmount;
  late final TextEditingController _maxAmount;

  @override
  void initState() {
    super.initState();
    final f = ref.read(expenseFiltersProvider);
    _categoryId = f.categoryId;
    _animalId = f.animalId;
    _paymentMethod = f.paymentMethod;
    _minAmount = TextEditingController(text: f.minAmount?.toString() ?? '');
    _maxAmount = TextEditingController(text: f.maxAmount?.toString() ?? '');
  }

  @override
  void dispose() {
    _minAmount.dispose();
    _maxAmount.dispose();
    super.dispose();
  }

  void _apply() {
    ref.read(expenseFiltersProvider.notifier).state = ExpenseFilters(
      categoryId: _categoryId,
      animalId: _animalId,
      paymentMethod: _paymentMethod,
      minAmount: double.tryParse(_minAmount.text.trim()),
      maxAmount: double.tryParse(_maxAmount.text.trim()),
    );
    Navigator.of(context).pop();
  }

  void _clear() {
    ref.read(expenseFiltersProvider.notifier).state = const ExpenseFilters();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(expenseCategoriesProvider);
    final animalsAsync = ref.watch(activeFeedAnimalsProvider);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(AppStrings.filterTitle, style: AppTextStyles.h2, textAlign: TextAlign.right),
              const SizedBox(height: 14),
              categoriesAsync.when(
                data: (categories) => DropdownButtonFormField<String?>(
                  initialValue: _categoryId,
                  decoration: InputDecoration(labelText: AppStrings.fieldCategory, filled: true, fillColor: AppColors.appBg),
                  items: [
                    DropdownMenuItem(value: null, child: Text(AppStrings.filterAny)),
                    for (final c in categories) DropdownMenuItem(value: c.id, child: Text(c.nameUrdu)),
                  ],
                  onChanged: (v) => setState(() => _categoryId = v),
                ),
                loading: () => const SizedBox.shrink(),
                error: (_, _) => const SizedBox.shrink(),
              ),
              const SizedBox(height: 12),
              animalsAsync.when(
                data: (animals) => DropdownButtonFormField<String?>(
                  initialValue: _animalId,
                  decoration: InputDecoration(labelText: AppStrings.fieldLinkedAnimal, filled: true, fillColor: AppColors.appBg),
                  items: [
                    DropdownMenuItem(value: null, child: Text(AppStrings.filterAny)),
                    for (final a in animals) DropdownMenuItem(value: a.id, child: Text(a.displayName)),
                  ],
                  onChanged: (v) => setState(() => _animalId = v),
                ),
                loading: () => const SizedBox.shrink(),
                error: (_, _) => const SizedBox.shrink(),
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
              const SizedBox(height: 12),
              Text(AppStrings.filterAmountRange, style: AppTextStyles.caption, textAlign: TextAlign.right),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _minAmount,
                      textAlign: TextAlign.center,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d{0,8}(\.\d{0,2})?'))],
                      decoration: InputDecoration(labelText: AppStrings.minAmount, filled: true, fillColor: AppColors.appBg),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _maxAmount,
                      textAlign: TextAlign.center,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d{0,8}(\.\d{0,2})?'))],
                      decoration: InputDecoration(labelText: AppStrings.maxAmount, filled: true, fillColor: AppColors.appBg),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(onPressed: _clear, child: Text(AppStrings.clearFilters)),
                  ),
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
