import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../feed/presentation/providers/feed_providers.dart';
import '../../../suppliers/presentation/supplier_display.dart';
import '../../domain/expense.dart';
import '../providers/expense_providers.dart';

Future<void> showAddExpenseSheet(BuildContext context, {Expense? existing}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => _AddExpenseSheet(existing: existing),
  );
}

class _AddExpenseSheet extends ConsumerStatefulWidget {
  const _AddExpenseSheet({this.existing});

  final Expense? existing;

  @override
  ConsumerState<_AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends ConsumerState<_AddExpenseSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _amount;
  late final TextEditingController _supplier;
  late final TextEditingController _quantity;
  late final TextEditingController _unit;
  late final TextEditingController _notes;
  late DateTime _expenseDate;
  String? _categoryId;
  String? _paymentMethod;
  String? _animalId;
  File? _newReceiptFile;
  String? _existingReceiptUrl;
  bool _isSaving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _categoryId = e?.categoryId;
    _expenseDate = e?.expenseDate ?? DateTime.now();
    _title = TextEditingController(text: e?.title ?? '');
    _amount = TextEditingController(text: e != null ? _fmt(e.amount) : '');
    _supplier = TextEditingController(text: e?.supplier ?? '');
    _quantity = TextEditingController(text: e?.quantity != null ? _fmt(e!.quantity!) : '');
    _unit = TextEditingController(text: e?.unit ?? '');
    _notes = TextEditingController(text: e?.notes ?? '');
    _paymentMethod = e?.paymentMethod;
    _animalId = e?.animalId;
    _existingReceiptUrl = e?.receiptUrl;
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
    _title.dispose();
    _amount.dispose();
    _supplier.dispose();
    _quantity.dispose();
    _unit.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickReceipt() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(AppStrings.takePhoto, textAlign: TextAlign.right),
              onTap: () => Navigator.of(context).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(AppStrings.chooseFromGallery, textAlign: TextAlign.right),
              onTap: () => Navigator.of(context).pop(ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;

    final picked = await ImagePicker().pickImage(source: source, imageQuality: 80, maxWidth: 1600);
    if (picked != null) setState(() => _newReceiptFile = File(picked.path));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_categoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.fieldRequired), backgroundColor: AppColors.expenseRed),
      );
      return;
    }
    final today = DateTime.now();
    if (_expenseDate.isAfter(DateTime(today.year, today.month, today.day))) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.futureDateError), backgroundColor: AppColors.expenseRed),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final repo = ref.read(expenseRepositoryProvider);
      final farmId = ref.read(currentProfileProvider).valueOrNull!.farmId;

      final writeMap = Expense.writeMap(
        categoryId: _categoryId!,
        title: _title.text.trim(),
        expenseDate: _expenseDate,
        amount: double.parse(_amount.text.trim()),
        supplier: _supplier.text.trim().isEmpty ? null : _supplier.text.trim(),
        paymentMethod: _paymentMethod,
        animalId: _animalId,
        quantity: double.tryParse(_quantity.text.trim()),
        unit: _unit.text.trim().isEmpty ? null : _unit.text.trim(),
        receiptUrl: _existingReceiptUrl,
        notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      );

      String expenseId;
      if (_isEditing) {
        expenseId = widget.existing!.id;
        await repo.update(expenseId, writeMap);
      } else {
        final created = await repo.create(writeMap, farmId);
        expenseId = created.id;
      }

      // Kept out of the outer try/catch on purpose: the expense record above
      // has already committed, so a receipt failure here must not be reported
      // as a generic "everything failed" error (which previously left the
      // sheet open looking broken while a real row had already been saved --
      // a retry then created a duplicate expense).
      var receiptFailed = false;
      if (_newReceiptFile != null) {
        try {
          final path = await repo.uploadReceipt(farmId: farmId, expenseId: expenseId, file: _newReceiptFile!);
          await repo.update(expenseId, {'receipt_url': path});
        } catch (_) {
          receiptFailed = true;
        }
      }

      ref.invalidate(expenseListProvider);
      ref.invalidate(expenseRangeAmountsProvider);
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        receiptFailed
            ? SnackBar(content: Text(AppStrings.receiptUploadFailed), backgroundColor: AppColors.expenseRed)
            : SnackBar(content: Text(AppStrings.expenseSavedSuccess), backgroundColor: AppColors.primaryDarkGreen),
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

  // Goods-type categories where a quantity/unit makes sense. Bill/service
  // categories (cleaning, electricity, doctor fee, transport, repair, labor,
  // water, other) and anything unrecognized default to hidden.
  static const _quantityCategoryKeys = {'medicine', 'farm_supplies', 'fodder', 'wanda', 'vaccine'};

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(expenseCategoriesProvider);
    final animalsAsync = ref.watch(activeFeedAnimalsProvider);

    String? selectedCategoryKey;
    for (final c in categoriesAsync.valueOrNull ?? const []) {
      if (c.id == _categoryId) {
        selectedCategoryKey = c.nameKey;
        break;
      }
    }
    final showsQuantity = _quantityCategoryKeys.contains(selectedCategoryKey);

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
                  _isEditing ? AppStrings.editExpenseTitle : AppStrings.addExpenseTitle,
                  style: AppTextStyles.h2,
                  textAlign: TextAlign.right,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _title,
                  textAlign: TextAlign.right,
                  decoration: InputDecoration(labelText: AppStrings.fieldTitle, filled: true, fillColor: AppColors.appBg),
                  validator: (v) => (v == null || v.trim().isEmpty) ? AppStrings.fieldRequired : null,
                ),
                const SizedBox(height: 12),
                categoriesAsync.when(
                  data: (categories) {
                    // Feed (چارہ/ونڈا) is now owned entirely by the daily feed
                    // module (animal_daily_feed) -- offering it here would let
                    // someone log the same feed cost twice. Kept in the DB (not
                    // deleted) and still shown if an existing expense already
                    // used one of these, so editing old data doesn't break.
                    const hiddenKeys = {'fodder', 'wanda'};
                    final visibleCategories = [
                      for (final c in categories)
                        if (!hiddenKeys.contains(c.nameKey) || c.id == _categoryId) c,
                    ];
                    return DropdownButtonFormField<String>(
                      initialValue: _categoryId,
                      decoration: InputDecoration(labelText: AppStrings.fieldCategory, filled: true, fillColor: AppColors.appBg),
                      items: [
                        for (final c in visibleCategories) DropdownMenuItem(value: c.id, child: Text(c.nameUrdu)),
                      ],
                      onChanged: (v) => setState(() => _categoryId = v),
                    );
                  },
                  loading: () => const LinearProgressIndicator(),
                  error: (_, _) => const SizedBox.shrink(),
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _expenseDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                      locale: const Locale('ur'),
                    );
                    if (picked != null) setState(() => _expenseDate = picked);
                  },
                  child: InputDecorator(
                    decoration: InputDecoration(labelText: AppStrings.fieldDate, filled: true, fillColor: AppColors.appBg),
                    child: Text(
                      '${_expenseDate.year}-${_expenseDate.month.toString().padLeft(2, '0')}-${_expenseDate.day.toString().padLeft(2, '0')}',
                      textDirection: TextDirection.ltr,
                      style: AppTextStyles.body,
                    ),
                  ),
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
                TextFormField(
                  controller: _supplier,
                  textAlign: TextAlign.right,
                  decoration: InputDecoration(labelText: AppStrings.fieldSupplier, filled: true, fillColor: AppColors.appBg),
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
                animalsAsync.when(
                  data: (animals) => DropdownButtonFormField<String?>(
                    initialValue: _animalId,
                    decoration: InputDecoration(labelText: AppStrings.fieldLinkedAnimal, filled: true, fillColor: AppColors.appBg),
                    items: [
                      DropdownMenuItem(value: null, child: Text(AppStrings.noneOption)),
                      for (final a in animals) DropdownMenuItem(value: a.id, child: Text(a.displayName)),
                    ],
                    onChanged: (v) => setState(() => _animalId = v),
                  ),
                  loading: () => const SizedBox.shrink(),
                  error: (_, _) => const SizedBox.shrink(),
                ),
                if (showsQuantity) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _quantity,
                          textAlign: TextAlign.center,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d{0,6}(\.\d{0,2})?'))],
                          decoration: InputDecoration(labelText: AppStrings.fieldQuantity, filled: true, fillColor: AppColors.appBg),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _unit,
                          textAlign: TextAlign.right,
                          decoration: InputDecoration(labelText: AppStrings.fieldUnit, filled: true, fillColor: AppColors.appBg),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    if (_newReceiptFile != null) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(_newReceiptFile!, width: 44, height: 44, fit: BoxFit.cover),
                      ),
                      const SizedBox(width: 10),
                      IconButton(
                        onPressed: () => setState(() => _newReceiptFile = null),
                        icon: const Icon(Icons.close_rounded, color: AppColors.expenseRed),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pickReceipt,
                        icon: const Icon(Icons.upload_file_outlined, size: 20),
                        label: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Text(
                            _newReceiptFile != null || _existingReceiptUrl != null
                                ? AppStrings.viewReceipt
                                : AppStrings.uploadReceipt,
                            style: AppTextStyles.body,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        ),
                      ),
                    ),
                  ],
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
