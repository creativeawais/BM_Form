import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/app_number_format.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/error_state_view.dart';
import '../../../core/widgets/skeleton_box.dart';
import '../domain/medicine.dart';
import 'providers/medicine_providers.dart';

enum _MedicineFilter { all, lowStock, expired, expiringSoon }

class MedicinesListScreen extends ConsumerStatefulWidget {
  const MedicinesListScreen({super.key});

  @override
  ConsumerState<MedicinesListScreen> createState() => _MedicinesListScreenState();
}

class _MedicinesListScreenState extends ConsumerState<MedicinesListScreen> {
  _MedicineFilter _filter = _MedicineFilter.all;

  Future<void> _confirmDelete(Medicine medicine) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppStrings.deleteMedicineConfirmTitle),
        content: Text(AppStrings.deleteMedicineConfirmBody),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(AppStrings.no)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.expenseRed),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(AppStrings.yes),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ref.read(medicineRepositoryProvider).delete(medicine.id);
      ref.invalidate(medicinesProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.medicineDeleted), backgroundColor: AppColors.primaryDarkGreen),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.genericError), backgroundColor: AppColors.expenseRed),
      );
    }
  }

  List<Medicine> _applyFilter(List<Medicine> medicines) {
    switch (_filter) {
      case _MedicineFilter.all:
        return medicines;
      case _MedicineFilter.lowStock:
        return medicines.where((m) => m.isLowStock).toList();
      case _MedicineFilter.expired:
        return medicines.where((m) => m.isExpired).toList();
      case _MedicineFilter.expiringSoon:
        return medicines.where((m) => m.isExpiringSoon).toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    final medicinesAsync = ref.watch(medicinesProvider);

    return Scaffold(
      backgroundColor: AppColors.appBg,
      appBar: AppBar(title: Text(AppStrings.medicines)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: SizedBox(
              height: 36,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _FilterChip(label: AppStrings.statusFilterAll, selected: _filter == _MedicineFilter.all, onTap: () => setState(() => _filter = _MedicineFilter.all)),
                  const SizedBox(width: 8),
                  _FilterChip(label: AppStrings.filterLowStock, selected: _filter == _MedicineFilter.lowStock, onTap: () => setState(() => _filter = _MedicineFilter.lowStock)),
                  const SizedBox(width: 8),
                  _FilterChip(label: AppStrings.filterExpired, selected: _filter == _MedicineFilter.expired, onTap: () => setState(() => _filter = _MedicineFilter.expired)),
                  const SizedBox(width: 8),
                  _FilterChip(label: AppStrings.filterExpiringSoon, selected: _filter == _MedicineFilter.expiringSoon, onTap: () => setState(() => _filter = _MedicineFilter.expiringSoon)),
                ],
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primaryGreen,
              onRefresh: () async => ref.invalidate(medicinesProvider),
              child: medicinesAsync.when(
                data: (all) {
                  final medicines = _applyFilter(all);
                  if (medicines.isEmpty) {
                    return ListView(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 60),
                          child: EmptyStateView(
                            message: AppStrings.noMedicinesFound,
                            icon: Icons.medication_outlined,
                            actionLabel: AppStrings.addFirstMedicine,
                            onAction: () => context.push('/medicines/add'),
                          ),
                        ),
                      ],
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: medicines.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 10),
                    itemBuilder: (context, index) => _MedicineCard(
                      medicine: medicines[index],
                      onTap: () => context.push('/medicines/${medicines[index].id}/edit'),
                      onDelete: () => _confirmDelete(medicines[index]),
                    ),
                  );
                },
                loading: () => ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: 6,
                  separatorBuilder: (context, index) => const SizedBox(height: 10),
                  itemBuilder: (context, index) => const SkeletonBox(height: 96, borderRadius: 16),
                ),
                error: (_, _) => ErrorStateView(onRetry: () => ref.invalidate(medicinesProvider)),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primaryGreen,
        onPressed: () => context.push('/medicines/add'),
        child: const Icon(Icons.add_rounded, color: AppColors.white),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryGreen : AppColors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? AppColors.primaryGreen : AppColors.border),
        ),
        child: Text(
          label,
          style: AppTextStyles.caption.copyWith(
            color: selected ? AppColors.white : AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _MedicineCard extends StatelessWidget {
  const _MedicineCard({required this.medicine, required this.onTap, required this.onDelete});

  final Medicine medicine;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start, // = right edge under RTL
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(medicine.name, style: AppTextStyles.title, textAlign: TextAlign.right),
                        if (medicine.medicineType != null && medicine.medicineType!.isNotEmpty)
                          Text(medicine.medicineType!, style: AppTextStyles.caption, textAlign: TextAlign.right),
                        if (medicine.manufacturer != null && medicine.manufacturer!.isNotEmpty)
                          Text(medicine.manufacturer!, style: AppTextStyles.caption, textAlign: TextAlign.right),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${AppNumberFormat.quantity(medicine.currentStock)} ${medicine.unit}',
                        textDirection: TextDirection.ltr,
                        style: AppTextStyles.title.copyWith(fontWeight: FontWeight.w800),
                      ),
                      if (medicine.expiryDate != null)
                        Text(
                          DateFormat('d MMMM yyyy', 'ur').format(medicine.expiryDate!),
                          style: AppTextStyles.caption,
                        ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: AppColors.expenseRed, size: 20),
                    onPressed: onDelete,
                  ),
                ],
              ),
              if (medicine.isLowStock || medicine.isExpired || medicine.isExpiringSoon) ...[
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 6,
                  children: [
                    if (medicine.isExpired) _AlertBadge(label: AppStrings.expiredLabel, color: AppColors.expenseRed),
                    if (medicine.isExpiringSoon) _AlertBadge(label: AppStrings.expiringSoonLabel, color: AppColors.warningOrange),
                    if (medicine.isLowStock) _AlertBadge(label: AppStrings.lowStockLabel, color: AppColors.warningOrange),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AlertBadge extends StatelessWidget {
  const _AlertBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(999)),
      child: Text(label, style: AppTextStyles.caption.copyWith(color: color, fontWeight: FontWeight.w600)),
    );
  }
}
