import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../animals/domain/animal.dart';
import '../../domain/milk_entry.dart';
import '../providers/milk_providers.dart';

// Opened by tapping a row on the "روزانہ" tab -- lets the user fix a single
// day's entry for one animal without going through the bulk-entry screen.
Future<void> showSingleMilkEntrySheet(
  BuildContext context, {
  required MilkEntry entry,
  required Animal? animal,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => _SingleMilkEntrySheet(entry: entry, animal: animal),
  );
}

class _SingleMilkEntrySheet extends ConsumerStatefulWidget {
  const _SingleMilkEntrySheet({required this.entry, required this.animal});

  final MilkEntry entry;
  final Animal? animal;

  @override
  ConsumerState<_SingleMilkEntrySheet> createState() => _SingleMilkEntrySheetState();
}

class _SingleMilkEntrySheetState extends ConsumerState<_SingleMilkEntrySheet> {
  late final TextEditingController _morning;
  late final TextEditingController _evening;
  late final TextEditingController _afternoon;
  bool _isSaving = false;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _morning = TextEditingController(text: _fmt(widget.entry.morningQty));
    _evening = TextEditingController(text: _fmt(widget.entry.eveningQty));
    _afternoon = TextEditingController(text: _fmt(widget.entry.afternoonQty));
  }

  @override
  void dispose() {
    _morning.dispose();
    _evening.dispose();
    _afternoon.dispose();
    super.dispose();
  }

  String _fmt(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      final writeMap = MilkEntry.writeMap(
        farmId: widget.entry.farmId,
        animalId: widget.entry.animalId,
        entryDate: widget.entry.entryDate,
        morningQty: double.tryParse(_morning.text.trim()) ?? 0,
        eveningQty: double.tryParse(_evening.text.trim()) ?? 0,
        afternoonQty: double.tryParse(_afternoon.text.trim()) ?? 0,
      );
      await ref.read(milkRepositoryProvider).upsertOne(writeMap);
      ref.invalidate(milkEntriesForDateProvider(widget.entry.entryDate));
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.milkEntriesSaved),
          backgroundColor: AppColors.primaryDarkGreen,
        ),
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
        title: Text(AppStrings.deleteMilkEntryConfirmTitle),
        content: Text(AppStrings.deleteMilkEntryConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(AppStrings.no),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.expenseRed),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(AppStrings.yes),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _isDeleting = true);
    try {
      await ref.read(milkRepositoryProvider).deleteEntry(widget.entry.id);
      ref.invalidate(milkEntriesForDateProvider(widget.entry.entryDate));
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.milkEntryDeleted),
          backgroundColor: AppColors.primaryDarkGreen,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.genericError), backgroundColor: AppColors.expenseRed),
      );
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = _isSaving || _isDeleting;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.animal?.displayName ?? widget.entry.animalId,
              style: AppTextStyles.h2,
              textAlign: TextAlign.right,
            ),
            const SizedBox(height: 4),
            Text(
              DateFormat('d MMMM yyyy', 'ur').format(widget.entry.entryDate),
              style: AppTextStyles.caption,
              textAlign: TextAlign.right,
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(child: _SheetField(label: AppStrings.morning, controller: _morning)),
                const SizedBox(width: 10),
                Expanded(child: _SheetField(label: AppStrings.evening, controller: _evening)),
                const SizedBox(width: 10),
                Expanded(child: _SheetField(label: AppStrings.afternoon, controller: _afternoon)),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: busy ? null : _delete,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.expenseRed,
                      side: const BorderSide(color: AppColors.expenseRed),
                    ),
                    icon: _isDeleting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.delete_outline),
                    label: Text(AppStrings.deleteAction),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: AppColors.primaryGreen),
                    onPressed: busy ? null : _save,
                    child: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.white),
                          )
                        : Text(AppStrings.save),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetField extends StatelessWidget {
  const _SheetField({required this.label, required this.controller});

  final String label;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      textAlign: TextAlign.center,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d{0,3}(\.\d{0,2})?')),
      ],
      decoration: InputDecoration(labelText: label, isDense: true),
    );
  }
}
