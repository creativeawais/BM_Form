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
import '../../../core/widgets/milk_production_chart.dart';
import '../../../core/widgets/section_heading.dart';
import '../../../core/widgets/skeleton_box.dart';
import '../../expenses/presentation/providers/expense_providers.dart';
import '../../feed/presentation/providers/feed_providers.dart';
import '../../feed/presentation/widgets/feed_cost_breakdown_view.dart';
import '../../milk/presentation/providers/milk_providers.dart';
import '../../treatments/presentation/providers/treatment_providers.dart';
import '../../treatments/presentation/treatment_display.dart';
import '../../vaccinations/presentation/providers/vaccination_providers.dart';
import '../../vaccinations/presentation/widgets/add_vaccination_sheet.dart';
import '../domain/animal.dart';
import 'animal_status_display.dart';
import 'providers/animal_providers.dart';
import 'widgets/animal_avatar.dart';
import 'widgets/status_badge.dart';

class AnimalProfileScreen extends ConsumerWidget {
  const AnimalProfileScreen({required this.animalId, super.key});

  final String animalId;

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, Animal animal) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppStrings.deleteAnimalConfirmTitle),
        content: Text(AppStrings.deleteAnimalConfirmBody),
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

    try {
      await ref.read(animalRepositoryProvider).softDelete(animal.id);
      ref.invalidate(animalListProvider);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.animalDeletedSuccess),
          backgroundColor: AppColors.primaryDarkGreen,
        ),
      );
      context.pop();
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.genericError), backgroundColor: AppColors.expenseRed),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final animalAsync = ref.watch(animalByIdProvider(animalId));
    final animal = animalAsync.valueOrNull;

    return Scaffold(
      backgroundColor: AppColors.appBg,
      appBar: AppBar(
        title: Text(animal?.displayName ?? AppStrings.animals),
        actions: animal == null
            ? null
            : [
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: AppStrings.editAction,
                  onPressed: () => context.push('/animals/${animal.id}/edit'),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: AppColors.expenseRed),
                  tooltip: AppStrings.deleteAction,
                  onPressed: () => _confirmDelete(context, ref, animal),
                ),
              ],
      ),
      body: animalAsync.when(
        data: (animal) => _AnimalProfileBody(animal: animal),
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primaryGreen),
        ),
        error: (_, _) => ErrorStateView(
          onRetry: () => ref.invalidate(animalByIdProvider(animalId)),
        ),
      ),
    );
  }
}

class _AnimalProfileBody extends StatelessWidget {
  const _AnimalProfileBody({required this.animal});

  final Animal animal;

  static const _tabTitles = [
    AppStrings.tabSummary,
    AppStrings.milk,
    AppStrings.treatment,
    AppStrings.medicines,
    AppStrings.vaccination,
    AppStrings.expenses,
    AppStrings.notes,
  ];

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: _tabTitles.length,
      child: Column(
        children: [
          _ProfileHeader(animal: animal),
          _SummaryStrip(animal: animal),
          Container(
            color: AppColors.white,
            child: TabBar(
              isScrollable: true,
              labelColor: AppColors.primaryGreen,
              unselectedLabelColor: AppColors.textSecondary,
              indicatorColor: AppColors.primaryGreen,
              tabs: [for (final title in _tabTitles) Tab(text: title)],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                _SummaryTab(animal: animal),
                _MilkTab(animal: animal),
                _TreatmentsTab(animal: animal),
                _MedicinesUsedTab(animal: animal),
                _VaccinationsTab(animal: animal),
                // Feed cost is wired (Phase 8). Treatment/vet/general expense
                // sources stay as their own TODO section inside the tab so
                // they can slot in without another tab-structure change.
                _ExpensesTab(animal: animal),
                _NotesTab(animal: animal),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.animal});

  final Animal animal;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.white,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Column(
        children: [
          AnimalAvatar(imagePath: animal.imagePath, updatedAt: animal.updatedAt, size: 96),
          const SizedBox(height: 12),
          Text(animal.displayName, style: AppTextStyles.h2, textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text(
            [animal.tagNumber, if (animal.breed != null) animal.breed!, animal.age].join('  •  '),
            style: AppTextStyles.body,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              StatusBadge(
                label: AnimalStatusDisplay.statusLabel(animal.status),
                color: AnimalStatusDisplay.statusColor(animal.status),
              ),
              StatusBadge(
                label: AnimalStatusDisplay.healthStatusLabel(animal.healthStatus),
                color: AnimalStatusDisplay.healthStatusColor(animal.healthStatus),
              ),
              if (animal.isPregnant)
                const StatusBadge(
                  label: AppStrings.fieldIsPregnant,
                  color: AppColors.medicinePurple,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// موجودہ دودھ اوسط comes from Animal.avgDailyMilk (7-day average, replicated
// in AnimalRepository.getById); the rest come from animal_profitability.
class _SummaryStrip extends ConsumerWidget {
  const _SummaryStrip({required this.animal});

  final Animal animal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profitability = ref.watch(animalProfitabilityProvider(animal.id)).valueOrNull;

    final stats = <(String, Color, double?)>[
      (AppStrings.currentMilkAverage, AppColors.milkBlue, animal.avgDailyMilk),
      (AppStrings.totalMilkProduced, AppColors.milkBlue, profitability?.totalMilkQty),
      (AppStrings.totalIncome, AppColors.primaryGreen, profitability?.totalIncome),
      (AppStrings.totalExpenses, AppColors.expenseRed, profitability?.totalExpenses),
      (AppStrings.estimatedProfit, AppColors.primaryGreen, profitability?.netProfit),
    ];

    return Container(
      color: AppColors.white,
      padding: const EdgeInsets.only(bottom: 12),
      child: SizedBox(
        height: 78,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: [
            for (final stat in stats)
              Padding(
                padding: const EdgeInsets.only(left: 10),
                child: _StatChip(label: stat.$1, color: stat.$2, value: stat.$3),
              ),
          ],
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.label, required this.color, required this.value});

  final String label;
  final Color color;
  final double? value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 132,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            AppNumberFormat.precise(value ?? 0),
            textDirection: TextDirection.ltr,
            style: AppTextStyles.title.copyWith(color: color, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: AppTextStyles.caption,
            textAlign: TextAlign.right,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _MilkTab extends ConsumerWidget {
  const _MilkTab({required this.animal});

  final Animal animal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entriesAsync = ref.watch(animalMilkLast30DaysProvider(animal.id));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeading(title: AppStrings.milkChart30DaysTitle, icon: Icons.water_drop_outlined),
        const SizedBox(height: 12),
        entriesAsync.when(
          data: (entries) {
            if (entries.isEmpty) {
              return EmptyStateView(message: AppStrings.noRecordsYet, icon: Icons.water_drop_outlined);
            }
            return Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
                child: MilkProductionChart(
                  values: [for (final e in entries) e.totalQty],
                  labels: [for (final e in entries) DateFormat('d/M').format(e.entryDate)],
                ),
              ),
            );
          },
          loading: () => const SkeletonBox(height: 220),
          error: (_, _) => ErrorStateView(
            onRetry: () => ref.invalidate(animalMilkLast30DaysProvider(animal.id)),
          ),
        ),
      ],
    );
  }
}

class _ExpensesTab extends ConsumerWidget {
  const _ExpensesTab({required this.animal});

  final Animal animal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final breakdownAsync = ref.watch(animalFeedCostBreakdownProvider(animal.id));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeading(title: AppStrings.expensesTabFeedSection, icon: Icons.grass_outlined),
        const SizedBox(height: 12),
        breakdownAsync.when(
          data: (breakdown) => FeedCostBreakdownView(breakdown: breakdown),
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: CircularProgressIndicator(color: AppColors.primaryGreen)),
          ),
          error: (_, _) => ErrorStateView(
            onRetry: () => ref.invalidate(animalFeedCostBreakdownProvider(animal.id)),
          ),
        ),
        const SizedBox(height: 24),
        SectionHeading(title: AppStrings.expensesTabGeneralSection, icon: Icons.receipt_long_outlined),
        const SizedBox(height: 12),
        Consumer(
          builder: (context, ref, _) {
            final expensesAsync = ref.watch(animalExpensesProvider(animal.id));
            return expensesAsync.when(
              data: (expenses) {
                if (expenses.isEmpty) {
                  return EmptyStateView(message: AppStrings.noRecordsYet, icon: Icons.receipt_long_outlined);
                }
                return Column(
                  children: [
                    for (final expense in expenses)
                      Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          title: Text(expense.title, style: AppTextStyles.body, textAlign: TextAlign.right),
                          subtitle: Text(
                            DateFormat('d MMMM yyyy', 'ur').format(expense.expenseDate),
                            style: AppTextStyles.caption,
                            textAlign: TextAlign.right,
                          ),
                          trailing: Text(
                            AppNumberFormat.precise(expense.amount),
                            textDirection: TextDirection.ltr,
                            style: AppTextStyles.title.copyWith(
                              color: AppColors.expenseRed,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: CircularProgressIndicator(color: AppColors.primaryGreen)),
              ),
              error: (_, _) => ErrorStateView(
                onRetry: () => ref.invalidate(animalExpensesProvider(animal.id)),
              ),
            );
          },
        ),
        const SizedBox(height: 24),
        SectionHeading(title: AppStrings.expensesTabTreatmentSection, icon: Icons.healing_outlined),
        const SizedBox(height: 12),
        Consumer(
          builder: (context, ref, _) {
            final treatmentsAsync = ref.watch(animalTreatmentsProvider(animal.id));
            final vaccinationsAsync = ref.watch(animalVaccinationsProvider(animal.id));
            if (treatmentsAsync.isLoading || vaccinationsAsync.isLoading) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: CircularProgressIndicator(color: AppColors.primaryGreen)),
              );
            }
            final treatmentTotal =
                (treatmentsAsync.valueOrNull ?? const []).fold(0.0, (sum, t) => sum + t.totalCost);
            final vaccinationTotal =
                (vaccinationsAsync.valueOrNull ?? const []).fold(0.0, (sum, v) => sum + v.cost);
            if (treatmentTotal == 0 && vaccinationTotal == 0) {
              return EmptyStateView(message: AppStrings.noRecordsYet, icon: Icons.healing_outlined);
            }
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Text(
                          AppNumberFormat.precise(treatmentTotal),
                          textDirection: TextDirection.ltr,
                          style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700, color: AppColors.expenseRed),
                        ),
                        const Spacer(),
                        Text(AppStrings.treatment, style: AppTextStyles.caption),
                      ],
                    ),
                    const Divider(),
                    Row(
                      children: [
                        Text(
                          AppNumberFormat.precise(vaccinationTotal),
                          textDirection: TextDirection.ltr,
                          style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700, color: AppColors.expenseRed),
                        ),
                        const Spacer(),
                        Text(AppStrings.vaccination, style: AppTextStyles.caption),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _SummaryTab extends StatelessWidget {
  const _SummaryTab({required this.animal});

  final Animal animal;

  @override
  Widget build(BuildContext context) {
    final rows = <(String, String)>[
      (AppStrings.fieldTagNumber, animal.tagNumber),
      (AppStrings.fieldAnimalName, animal.name ?? AppStrings.notProvided),
      (AppStrings.fieldAnimalType, AnimalStatusDisplay.animalTypeLabel(animal.animalType)),
      (AppStrings.fieldBreed, animal.breed ?? AppStrings.notProvided),
      (AppStrings.fieldGender, AnimalStatusDisplay.genderLabel(animal.gender)),
      (AppStrings.fieldColor, animal.color ?? AppStrings.notProvided),
      (
        AppStrings.fieldWeight,
        animal.weight != null ? AppNumberFormat.quantity(animal.weight!) : AppStrings.notProvided,
      ),
      (AppStrings.animalAge, animal.age),
      (
        AppStrings.fieldDateOfBirth,
        animal.dateOfBirth != null
            ? DateFormat('d MMMM yyyy', 'ur').format(animal.dateOfBirth!)
            : AppStrings.notProvided,
      ),
      (
        AppStrings.fieldPurchaseDate,
        animal.purchaseDate != null
            ? DateFormat('d MMMM yyyy', 'ur').format(animal.purchaseDate!)
            : AppStrings.notProvided,
      ),
      (
        AppStrings.fieldPurchasePrice,
        animal.purchasePrice != null
            ? AppNumberFormat.money(animal.purchasePrice!)
            : AppStrings.notProvided,
      ),
      (AppStrings.fieldSourceSeller, animal.sourceSeller ?? AppStrings.notProvided),
      (AppStrings.fieldStatus, AnimalStatusDisplay.statusLabel(animal.status)),
      (AppStrings.fieldHealthStatus, AnimalStatusDisplay.healthStatusLabel(animal.healthStatus)),
      (AppStrings.fieldIsMilking, animal.isMilking ? AppStrings.yes : AppStrings.no),
      (AppStrings.fieldIsPregnant, animal.isPregnant ? AppStrings.yes : AppStrings.no),
    ];

    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: rows.length,
      separatorBuilder: (context, index) => const Divider(height: 1, color: AppColors.border),
      itemBuilder: (context, index) {
        final (label, value) = rows[index];
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            children: [
              Text(label, style: AppTextStyles.caption),
              const Spacer(),
              Flexible(
                child: Text(
                  value,
                  style: AppTextStyles.body,
                  textAlign: TextAlign.left,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _NotesTab extends ConsumerStatefulWidget {
  const _NotesTab({required this.animal});

  final Animal animal;

  @override
  ConsumerState<_NotesTab> createState() => _NotesTabState();
}

class _NotesTabState extends ConsumerState<_NotesTab> {
  late final TextEditingController _controller;
  bool _isSaving = false;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.animal.notes ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      final trimmed = _controller.text.trim();
      await ref
          .read(animalRepositoryProvider)
          .updateNotes(widget.animal.id, trimmed.isEmpty ? null : trimmed);
      ref.invalidate(animalByIdProvider(widget.animal.id));
      ref.invalidate(animalListProvider);
      if (!mounted) return;
      setState(() => _isEditing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.notesUpdatedSuccess),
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

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _isEditing
                ? TextField(
                    controller: _controller,
                    maxLines: null,
                    expands: true,
                    textAlign: TextAlign.right,
                    textAlignVertical: TextAlignVertical.top,
                    decoration: InputDecoration(
                      hintText: AppStrings.notes,
                      filled: true,
                      fillColor: AppColors.white,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  )
                : SingleChildScrollView(
                    child: Text(
                      _controller.text.isEmpty ? AppStrings.noRecordsYet : _controller.text,
                      style: AppTextStyles.body,
                      textAlign: TextAlign.right,
                    ),
                  ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 52,
            child: ElevatedButton.icon(
              onPressed: _isSaving
                  ? null
                  : () {
                      if (_isEditing) {
                        _save();
                      } else {
                        setState(() => _isEditing = true);
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              ),
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.white),
                    )
                  : Icon(
                      _isEditing ? Icons.check_rounded : Icons.edit_outlined,
                      color: AppColors.white,
                      size: 20,
                    ),
              label: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  _isEditing ? AppStrings.save : AppStrings.editAction,
                  style: AppTextStyles.button,
                  overflow: TextOverflow.visible,
                  softWrap: false,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TreatmentsTab extends ConsumerWidget {
  const _TreatmentsTab({required this.animal});

  final Animal animal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final treatmentsAsync = ref.watch(animalTreatmentsProvider(animal.id));

    return treatmentsAsync.when(
      data: (treatments) {
        if (treatments.isEmpty) {
          return EmptyStateView(message: AppStrings.noRecordsYet, icon: Icons.healing_outlined);
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: treatments.length,
          separatorBuilder: (context, index) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final t = treatments[index];
            return Card(
              child: ListTile(
                onTap: () => context.push('/treatments/${t.id}/edit'),
                title: Text(t.problem ?? '', style: AppTextStyles.body, textAlign: TextAlign.right),
                subtitle: Text(
                  DateFormat('d MMMM yyyy', 'ur').format(t.treatmentDate),
                  style: AppTextStyles.caption,
                  textAlign: TextAlign.right,
                ),
                trailing: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      AppNumberFormat.precise(t.totalCost),
                      textDirection: TextDirection.ltr,
                      style: AppTextStyles.title.copyWith(fontWeight: FontWeight.w800),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: TreatmentDisplay.recoveryStatusColor(t.recoveryStatus).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        TreatmentDisplay.recoveryStatusLabel(t.recoveryStatus),
                        style: AppTextStyles.caption.copyWith(
                          color: TreatmentDisplay.recoveryStatusColor(t.recoveryStatus),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primaryGreen)),
      error: (_, _) => ErrorStateView(onRetry: () => ref.invalidate(animalTreatmentsProvider(animal.id))),
    );
  }
}

// Medicines aren't animal-specific inventory -- this tab shows the flat
// list of medicine rows used across this animal's own treatments.
class _MedicinesUsedTab extends ConsumerWidget {
  const _MedicinesUsedTab({required this.animal});

  final Animal animal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final treatmentsAsync = ref.watch(animalTreatmentsProvider(animal.id));

    return treatmentsAsync.when(
      data: (treatments) {
        final rows = [
          for (final t in treatments)
            for (final m in t.medicines) (date: t.treatmentDate, medicine: m),
        ]..sort((a, b) => b.date.compareTo(a.date));

        if (rows.isEmpty) {
          return EmptyStateView(message: AppStrings.noRecordsYet, icon: Icons.medication_outlined);
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: rows.length,
          separatorBuilder: (context, index) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final row = rows[index];
            return Card(
              child: ListTile(
                title: Text(
                  row.medicine.medicineName ?? '',
                  style: AppTextStyles.body,
                  textAlign: TextAlign.right,
                ),
                subtitle: Text(
                  '${DateFormat('d MMMM yyyy', 'ur').format(row.date)} • '
                  '${AppStrings.fieldQuantityUsed}: ${AppNumberFormat.quantity(row.medicine.quantityUsed)}',
                  style: AppTextStyles.caption,
                  textAlign: TextAlign.right,
                ),
                trailing: Text(
                  AppNumberFormat.precise(row.medicine.cost),
                  textDirection: TextDirection.ltr,
                  style: AppTextStyles.title.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primaryGreen)),
      error: (_, _) => ErrorStateView(onRetry: () => ref.invalidate(animalTreatmentsProvider(animal.id))),
    );
  }
}

class _VaccinationsTab extends ConsumerWidget {
  const _VaccinationsTab({required this.animal});

  final Animal animal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vaccinationsAsync = ref.watch(animalVaccinationsProvider(animal.id));

    return vaccinationsAsync.when(
      data: (vaccinations) {
        if (vaccinations.isEmpty) {
          return EmptyStateView(message: AppStrings.noRecordsYet, icon: Icons.vaccines_outlined);
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: vaccinations.length,
          separatorBuilder: (context, index) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final v = vaccinations[index];
            return Card(
              child: ListTile(
                onTap: () => showAddVaccinationSheet(context, existing: v),
                title: Text(v.vaccineName, style: AppTextStyles.body, textAlign: TextAlign.right),
                subtitle: Text(
                  DateFormat('d MMMM yyyy', 'ur').format(v.vaccinationDate),
                  style: AppTextStyles.caption,
                  textAlign: TextAlign.right,
                ),
                trailing: Text(
                  AppNumberFormat.precise(v.cost),
                  textDirection: TextDirection.ltr,
                  style: AppTextStyles.title.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primaryGreen)),
      error: (_, _) => ErrorStateView(onRetry: () => ref.invalidate(animalVaccinationsProvider(animal.id))),
    );
  }
}
