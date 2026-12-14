import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../feed/presentation/providers/feed_providers.dart';
import '../../domain/treatment_filters.dart';
import '../providers/treatment_providers.dart';
import '../treatment_display.dart';

Future<void> showTreatmentFilterSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => const _TreatmentFilterSheet(),
  );
}

class _TreatmentFilterSheet extends ConsumerStatefulWidget {
  const _TreatmentFilterSheet();

  @override
  ConsumerState<_TreatmentFilterSheet> createState() => _TreatmentFilterSheetState();
}

class _TreatmentFilterSheetState extends ConsumerState<_TreatmentFilterSheet> {
  late String? _animalId;
  late String? _recoveryStatus;
  late String? _doctorName;

  @override
  void initState() {
    super.initState();
    final f = ref.read(treatmentFiltersProvider);
    _animalId = f.animalId;
    _recoveryStatus = f.recoveryStatus;
    _doctorName = f.doctorName;
  }

  void _apply() {
    ref.read(treatmentFiltersProvider.notifier).state = TreatmentFilters(
      animalId: _animalId,
      recoveryStatus: _recoveryStatus,
      doctorName: _doctorName,
    );
    Navigator.of(context).pop();
  }

  void _clear() {
    ref.read(treatmentFiltersProvider.notifier).state = const TreatmentFilters();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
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
                initialValue: _recoveryStatus,
                decoration: InputDecoration(labelText: AppStrings.fieldRecoveryStatus, filled: true, fillColor: AppColors.appBg),
                items: [
                  DropdownMenuItem(value: null, child: Text(AppStrings.filterAny)),
                  for (final s in TreatmentDisplay.recoveryStatuses)
                    DropdownMenuItem(value: s, child: Text(TreatmentDisplay.recoveryStatusLabel(s))),
                ],
                onChanged: (v) => setState(() => _recoveryStatus = v),
              ),
              const SizedBox(height: 12),
              TextFormField(
                initialValue: _doctorName,
                textAlign: TextAlign.right,
                decoration: InputDecoration(labelText: AppStrings.fieldDoctorName, filled: true, fillColor: AppColors.appBg),
                onChanged: (v) => _doctorName = v.trim().isEmpty ? null : v.trim(),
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
