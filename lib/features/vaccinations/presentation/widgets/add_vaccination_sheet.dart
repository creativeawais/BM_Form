import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../feed/presentation/providers/feed_providers.dart';
import '../../domain/vaccination.dart';
import '../providers/vaccination_providers.dart';

Future<void> showAddVaccinationSheet(
  BuildContext context, {
  String? lockedAnimalId,
  Vaccination? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => _AddVaccinationSheet(lockedAnimalId: lockedAnimalId, existing: existing),
  );
}

class _AddVaccinationSheet extends ConsumerStatefulWidget {
  const _AddVaccinationSheet({this.lockedAnimalId, this.existing});

  final String? lockedAnimalId;
  final Vaccination? existing;

  @override
  ConsumerState<_AddVaccinationSheet> createState() => _AddVaccinationSheetState();
}

class _AddVaccinationSheetState extends ConsumerState<_AddVaccinationSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _vaccineName;
  late final TextEditingController _dose;
  late final TextEditingController _doctorName;
  late final TextEditingController _cost;
  late final TextEditingController _notes;
  late DateTime _vaccinationDate;
  DateTime? _nextVaccinationDate;
  String? _animalId;
  bool _isSaving = false;

  bool get _isEditing => widget.existing != null;
  bool get _animalLocked => widget.lockedAnimalId != null || _isEditing;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _animalId = widget.lockedAnimalId ?? e?.animalId;
    _vaccinationDate = e?.vaccinationDate ?? DateTime.now();
    _nextVaccinationDate = e?.nextVaccinationDate;
    _vaccineName = TextEditingController(text: e?.vaccineName ?? '');
    _dose = TextEditingController(text: e?.dose ?? '');
    _doctorName = TextEditingController(text: e?.doctorName ?? '');
    _cost = TextEditingController(text: e != null ? _fmt(e.cost) : '0');
    _notes = TextEditingController(text: e?.notes ?? '');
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
    _vaccineName.dispose();
    _dose.dispose();
    _doctorName.dispose();
    _cost.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_animalId == null) return;
    if (!_formKey.currentState!.validate()) return;
    if (_nextVaccinationDate != null && !_nextVaccinationDate!.isAfter(_vaccinationDate)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.nextDateMustBeLaterError), backgroundColor: AppColors.expenseRed),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final repo = ref.read(vaccinationRepositoryProvider);
      final farmId = ref.read(currentProfileProvider).valueOrNull!.farmId;
      final writeMap = Vaccination.writeMap(
        animalId: _animalId!,
        vaccineName: _vaccineName.text.trim(),
        vaccinationDate: _vaccinationDate,
        nextVaccinationDate: _nextVaccinationDate,
        dose: _dose.text.trim().isEmpty ? null : _dose.text.trim(),
        doctorName: _doctorName.text.trim().isEmpty ? null : _doctorName.text.trim(),
        cost: double.tryParse(_cost.text.trim()) ?? 0,
        notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      );

      if (_isEditing) {
        await repo.update(widget.existing!.id, writeMap);
      } else {
        await repo.create(writeMap, farmId);
      }

      ref.invalidate(upcomingVaccinationsProvider);
      ref.invalidate(vaccinationHistoryProvider);
      ref.invalidate(animalVaccinationsProvider(_animalId!));
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.vaccinationSavedSuccess), backgroundColor: AppColors.primaryDarkGreen),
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

  Widget _dateField(String label, DateTime? value, ValueChanged<DateTime> onPicked) {
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: value ?? DateTime.now(),
          firstDate: DateTime(2020),
          lastDate: DateTime(DateTime.now().year + 2),
          locale: const Locale('ur'),
        );
        if (picked != null) onPicked(picked);
      },
      child: InputDecorator(
        decoration: InputDecoration(labelText: label, filled: true, fillColor: AppColors.appBg),
        child: Text(
          value != null
              ? '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}'
              : AppStrings.selectDate,
          textDirection: TextDirection.ltr,
          style: AppTextStyles.body,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final animalsAsync = ref.watch(activeFeedAnimalsProvider);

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
                  _isEditing ? AppStrings.editVaccinationTitle : AppStrings.addVaccinationTitle,
                  style: AppTextStyles.h2,
                  textAlign: TextAlign.right,
                ),
                const SizedBox(height: 14),
                if (!_animalLocked)
                  animalsAsync.when(
                    data: (animals) => DropdownButtonFormField<String>(
                      initialValue: _animalId,
                      decoration: InputDecoration(labelText: AppStrings.fieldLinkedAnimal, filled: true, fillColor: AppColors.appBg),
                      items: [for (final a in animals) DropdownMenuItem(value: a.id, child: Text(a.displayName))],
                      onChanged: (v) => setState(() => _animalId = v),
                      validator: (v) => v == null ? AppStrings.fieldRequired : null,
                    ),
                    loading: () => const SizedBox.shrink(),
                    error: (_, _) => const SizedBox.shrink(),
                  ),
                if (!_animalLocked) const SizedBox(height: 12),
                TextFormField(
                  controller: _vaccineName,
                  textAlign: TextAlign.right,
                  decoration: InputDecoration(labelText: AppStrings.fieldVaccineName, filled: true, fillColor: AppColors.appBg),
                  validator: (v) => (v == null || v.trim().isEmpty) ? AppStrings.fieldRequired : null,
                ),
                const SizedBox(height: 12),
                _dateField(AppStrings.fieldVaccinationDate, _vaccinationDate, (d) => setState(() => _vaccinationDate = d)),
                const SizedBox(height: 12),
                _dateField(AppStrings.fieldNextVaccinationDate, _nextVaccinationDate, (d) => setState(() => _nextVaccinationDate = d)),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _dose,
                  textAlign: TextAlign.right,
                  decoration: InputDecoration(labelText: AppStrings.fieldDose, filled: true, fillColor: AppColors.appBg),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _doctorName,
                  textAlign: TextAlign.right,
                  decoration: InputDecoration(labelText: AppStrings.fieldDoctorName, filled: true, fillColor: AppColors.appBg),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _cost,
                  textAlign: TextAlign.center,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d{0,8}(\.\d{0,2})?'))],
                  decoration: InputDecoration(labelText: AppStrings.fieldAmount, filled: true, fillColor: AppColors.appBg),
                  validator: (v) {
                    final n = double.tryParse((v ?? '').trim());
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
                        ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.white))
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
