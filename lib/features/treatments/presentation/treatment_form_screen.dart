import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/app_number_format.dart';
import '../../../core/widgets/error_state_view.dart';
import '../../../core/widgets/section_heading.dart';
import '../../animals/presentation/providers/animal_providers.dart';
import '../../auth/presentation/providers/auth_providers.dart';
import '../../feed/presentation/providers/feed_providers.dart';
import '../../medicines/presentation/providers/medicine_providers.dart';
import '../domain/treatment.dart';
import 'providers/treatment_providers.dart';
import 'treatment_display.dart';
import 'widgets/treatment_medicine_row.dart';

class TreatmentFormScreen extends ConsumerStatefulWidget {
  const TreatmentFormScreen({this.treatmentId, this.lockedAnimalId, super.key});

  final String? treatmentId;
  final String? lockedAnimalId;

  @override
  ConsumerState<TreatmentFormScreen> createState() => _TreatmentFormScreenState();
}

class _TreatmentFormScreenState extends ConsumerState<TreatmentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _problem = TextEditingController();
  final _symptoms = TextEditingController();
  final _diagnosis = TextEditingController();
  final _doctorName = TextEditingController();
  final _treatmentDetails = TextEditingController();
  final _dose = TextEditingController();
  final _treatmentCost = TextEditingController(text: '0');
  final _doctorFee = TextEditingController(text: '0');
  final _notes = TextEditingController();
  DateTime _treatmentDate = DateTime.now();
  DateTime? _nextDoseDate;
  DateTime? _followupDate;
  String _recoveryStatus = 'ongoing';
  String? _animalId;
  File? _newAttachmentFile;
  String? _existingAttachmentUrl;
  final List<TreatmentMedicineRowControllers> _medicineRows = [];
  bool _isSaving = false;
  bool _prefilled = false;

  bool get _isEditing => widget.treatmentId != null;
  bool get _animalLocked => widget.lockedAnimalId != null || _isEditing;

  @override
  void initState() {
    super.initState();
    _animalId = widget.lockedAnimalId;
    for (final c in [_treatmentCost, _doctorFee]) {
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

  void _prefill(Treatment t) {
    if (_prefilled) return;
    _prefilled = true;
    _animalId = t.animalId;
    _treatmentDate = t.treatmentDate;
    _problem.text = t.problem ?? '';
    _symptoms.text = t.symptoms ?? '';
    _diagnosis.text = t.diagnosis ?? '';
    _doctorName.text = t.doctorName ?? '';
    _treatmentDetails.text = t.treatmentDetails ?? '';
    _dose.text = t.dose ?? '';
    _treatmentCost.text = _fmt(t.treatmentCost);
    _doctorFee.text = _fmt(t.doctorFee);
    _nextDoseDate = t.nextDoseDate;
    _followupDate = t.followupDate;
    _recoveryStatus = t.recoveryStatus;
    _existingAttachmentUrl = t.attachmentUrl;
    for (final m in t.medicines) {
      _medicineRows.add(TreatmentMedicineRowControllers(
        medicineId: m.medicineId,
        quantityText: _fmt(m.quantityUsed),
        costText: _fmt(m.cost),
      ));
    }
  }

  @override
  void dispose() {
    _problem.dispose();
    _symptoms.dispose();
    _diagnosis.dispose();
    _doctorName.dispose();
    _treatmentDetails.dispose();
    _dose.dispose();
    _treatmentCost.dispose();
    _doctorFee.dispose();
    _notes.dispose();
    for (final row in _medicineRows) {
      row.dispose();
    }
    super.dispose();
  }

  double get _medicinesCost => _medicineRows.fold(0.0, (sum, r) => sum + r.costVal);
  double get _totalCost =>
      (double.tryParse(_treatmentCost.text.trim()) ?? 0) + (double.tryParse(_doctorFee.text.trim()) ?? 0) + _medicinesCost;

  Future<void> _pickAttachment() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (picked != null) setState(() => _newAttachmentFile = File(picked.path));
  }

  Future<void> _maybeUpdateHealthStatus(String animalId) async {
    final animalRepo = ref.read(animalRepositoryProvider);
    final animal = await animalRepo.getById(animalId);
    String? targetStatus;
    if ((_recoveryStatus == 'ongoing' || _recoveryStatus == 'critical') && animal.healthStatus != 'under_treatment') {
      targetStatus = 'under_treatment';
    } else if (_recoveryStatus == 'recovered' && animal.healthStatus != 'healthy') {
      targetStatus = 'healthy';
    }
    if (targetStatus == null) return;
    if (!mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppStrings.healthStatusChangeConfirmTitle),
        content: Text(
          targetStatus == 'under_treatment'
              ? AppStrings.healthStatusChangeToTreatmentBody
              : AppStrings.healthStatusChangeToHealthyBody,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(AppStrings.no)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.primaryGreen),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(AppStrings.yes),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await animalRepo.update(animalId, {'health_status': targetStatus});
      ref.invalidate(animalByIdProvider(animalId));
    }
  }

  Future<void> _save() async {
    if (_animalId == null) return;
    if (!_formKey.currentState!.validate()) return;

    final validRows = _medicineRows.where((r) => r.isValid).toList();

    setState(() => _isSaving = true);
    try {
      final repo = ref.read(treatmentRepositoryProvider);
      final farmId = ref.read(currentProfileProvider).valueOrNull!.farmId;

      final writeMap = Treatment.writeMap(
        animalId: _animalId!,
        treatmentDate: _treatmentDate,
        recoveryStatus: _recoveryStatus,
        problem: _problem.text.trim().isEmpty ? null : _problem.text.trim(),
        symptoms: _symptoms.text.trim().isEmpty ? null : _symptoms.text.trim(),
        diagnosis: _diagnosis.text.trim().isEmpty ? null : _diagnosis.text.trim(),
        doctorName: _doctorName.text.trim().isEmpty ? null : _doctorName.text.trim(),
        treatmentDetails: _treatmentDetails.text.trim().isEmpty ? null : _treatmentDetails.text.trim(),
        dose: _dose.text.trim().isEmpty ? null : _dose.text.trim(),
        treatmentCost: double.tryParse(_treatmentCost.text.trim()) ?? 0,
        doctorFee: double.tryParse(_doctorFee.text.trim()) ?? 0,
        nextDoseDate: _nextDoseDate,
        followupDate: _followupDate,
        attachmentUrl: _existingAttachmentUrl,
        notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      );

      final medicineRows = [
        for (final r in validRows) (medicineId: r.medicineId!, quantityUsed: r.quantityVal, cost: r.costVal),
      ];

      String treatmentId;
      if (_isEditing) {
        treatmentId = widget.treatmentId!;
        await repo.updateWithMedicines(
          treatmentId: treatmentId,
          treatmentWriteMap: writeMap,
          farmId: farmId,
          medicineRows: medicineRows,
        );
      } else {
        treatmentId = await repo.createWithMedicines(
          treatmentWriteMap: writeMap,
          farmId: farmId,
          medicineRows: medicineRows,
        );
      }

      if (_newAttachmentFile != null) {
        final path = await repo.uploadPrescription(farmId: farmId, treatmentId: treatmentId, file: _newAttachmentFile!);
        await repo.setAttachmentUrl(treatmentId, path);
      }

      await _maybeUpdateHealthStatus(_animalId!);

      ref.invalidate(treatmentListProvider);
      ref.invalidate(treatmentRangeAmountsProvider);
      ref.invalidate(animalTreatmentsProvider(_animalId!));
      ref.invalidate(medicinesProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.treatmentSavedSuccess), backgroundColor: AppColors.primaryDarkGreen),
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

  Widget _dateField(String label, DateTime? value, DateTime firstDate, ValueChanged<DateTime> onPicked) {
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: value ?? DateTime.now(),
          firstDate: firstDate,
          lastDate: DateTime(DateTime.now().year + 2),
          locale: const Locale('ur'),
        );
        if (picked != null) onPicked(picked);
      },
      child: InputDecorator(
        decoration: InputDecoration(labelText: label, filled: true, fillColor: AppColors.white),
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

  Widget _buildBody() {
    final animalsAsync = ref.watch(activeFeedAnimalsProvider);
    final medicinesAsync = ref.watch(medicinesProvider);

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (!_animalLocked)
            animalsAsync.when(
              data: (animals) => DropdownButtonFormField<String>(
                initialValue: _animalId,
                decoration: InputDecoration(labelText: AppStrings.fieldLinkedAnimal, filled: true, fillColor: AppColors.white),
                items: [for (final a in animals) DropdownMenuItem(value: a.id, child: Text(a.displayName))],
                onChanged: (v) => setState(() => _animalId = v),
                validator: (v) => v == null ? AppStrings.fieldRequired : null,
              ),
              loading: () => const LinearProgressIndicator(),
              error: (_, _) => const SizedBox.shrink(),
            ),
          if (!_animalLocked) const SizedBox(height: 14),
          _dateField(AppStrings.fieldDate, _treatmentDate, DateTime(2020), (d) => setState(() => _treatmentDate = d)),
          const SizedBox(height: 20),
          SectionHeading(title: AppStrings.fieldProblem, icon: Icons.healing_outlined),
          const SizedBox(height: 12),
          TextFormField(
            controller: _problem,
            textAlign: TextAlign.right,
            decoration: InputDecoration(labelText: AppStrings.fieldProblem, filled: true, fillColor: AppColors.white),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _symptoms,
            textAlign: TextAlign.right,
            maxLines: 2,
            decoration: InputDecoration(labelText: AppStrings.fieldSymptoms, filled: true, fillColor: AppColors.white),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _diagnosis,
            textAlign: TextAlign.right,
            maxLines: 2,
            decoration: InputDecoration(labelText: AppStrings.fieldDiagnosis, filled: true, fillColor: AppColors.white),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _doctorName,
            textAlign: TextAlign.right,
            decoration: InputDecoration(labelText: AppStrings.fieldDoctorName, filled: true, fillColor: AppColors.white),
          ),
          const SizedBox(height: 20),
          SectionHeading(title: AppStrings.fieldTreatmentDetails, icon: Icons.medical_information_outlined),
          const SizedBox(height: 12),
          TextFormField(
            controller: _treatmentDetails,
            textAlign: TextAlign.right,
            maxLines: 3,
            decoration: InputDecoration(labelText: AppStrings.fieldTreatmentDetails, filled: true, fillColor: AppColors.white),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _dose,
            textAlign: TextAlign.right,
            decoration: InputDecoration(labelText: AppStrings.fieldDose, filled: true, fillColor: AppColors.white),
          ),
          const SizedBox(height: 20),
          SectionHeading(title: AppStrings.sectionMedicinesUsed, icon: Icons.medication_outlined),
          const SizedBox(height: 12),
          medicinesAsync.when(
            data: (medicines) => Column(
              children: [
                for (final row in _medicineRows)
                  TreatmentMedicineRow(
                    controllers: row,
                    medicines: medicines,
                    onChanged: () => setState(() {}),
                    onRemove: () => setState(() {
                      row.dispose();
                      _medicineRows.remove(row);
                    }),
                  ),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => setState(() => _medicineRows.add(TreatmentMedicineRowControllers())),
                    icon: const Icon(Icons.add_rounded),
                    label: Text(AppStrings.addMedicineRow),
                  ),
                ),
              ],
            ),
            loading: () => const LinearProgressIndicator(),
            error: (_, _) => const SizedBox.shrink(),
          ),
          const SizedBox(height: 20),
          SectionHeading(title: AppStrings.fieldTreatmentCost, icon: Icons.payments_outlined),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _treatmentCost,
                  textAlign: TextAlign.center,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d{0,8}(\.\d{0,2})?'))],
                  decoration: InputDecoration(labelText: AppStrings.fieldTreatmentCost, filled: true, fillColor: AppColors.white),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _doctorFee,
                  textAlign: TextAlign.center,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d{0,8}(\.\d{0,2})?'))],
                  decoration: InputDecoration(labelText: AppStrings.fieldDoctorFee, filled: true, fillColor: AppColors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.lightGreenBg, borderRadius: BorderRadius.circular(12)),
            child: Row(
              children: [
                Text(
                  AppNumberFormat.precise(_totalCost),
                  textDirection: TextDirection.ltr,
                  style: AppTextStyles.title.copyWith(fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                Text(AppStrings.totalCostLabel, style: AppTextStyles.caption),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SectionHeading(title: AppStrings.fieldNextDoseDate, icon: Icons.event_repeat_outlined),
          const SizedBox(height: 12),
          _dateField(AppStrings.fieldNextDoseDate, _nextDoseDate, DateTime.now(), (d) => setState(() => _nextDoseDate = d)),
          const SizedBox(height: 14),
          _dateField(AppStrings.fieldFollowupDate, _followupDate, DateTime.now(), (d) => setState(() => _followupDate = d)),
          const SizedBox(height: 20),
          SectionHeading(title: AppStrings.fieldRecoveryStatus, icon: Icons.monitor_heart_outlined),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _recoveryStatus,
            decoration: InputDecoration(labelText: AppStrings.fieldRecoveryStatus, filled: true, fillColor: AppColors.white),
            items: [
              for (final s in TreatmentDisplay.recoveryStatuses)
                DropdownMenuItem(value: s, child: Text(TreatmentDisplay.recoveryStatusLabel(s))),
            ],
            onChanged: (v) => setState(() => _recoveryStatus = v!),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: _pickAttachment,
            icon: const Icon(Icons.upload_file_outlined),
            label: Text(
              _newAttachmentFile != null || _existingAttachmentUrl != null
                  ? AppStrings.viewPrescription
                  : AppStrings.fieldPrescriptionUpload,
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _notes,
            textAlign: TextAlign.right,
            maxLines: 2,
            decoration: InputDecoration(labelText: AppStrings.notes, filled: true, fillColor: AppColors.white),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.appBg,
      appBar: AppBar(title: Text(_isEditing ? AppStrings.editTreatmentTitle : AppStrings.treatmentEntry)),
      body: !_isEditing
          ? _buildBody()
          : ref.watch(treatmentByIdProvider(widget.treatmentId!)).when(
                data: (treatment) {
                  _prefill(treatment);
                  return _buildBody();
                },
                loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primaryGreen)),
                error: (_, _) => ErrorStateView(onRetry: () => ref.invalidate(treatmentByIdProvider(widget.treatmentId!))),
              ),
    );
  }
}
