import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/error_state_view.dart';
import '../../animals/domain/animal.dart';
import '../domain/milk_collective_entry.dart';
import '../domain/milk_entry.dart';
import 'providers/bulk_milk_entry_controller.dart';
import 'providers/milk_providers.dart';
import 'widgets/bulk_entry_skeleton.dart';
import 'widgets/collective_milk_entry_card.dart';
import 'widgets/milk_date_selector.dart';
import 'widgets/milk_entry_row.dart';
import 'widgets/milk_summary_strip.dart';

class BulkMilkEntryScreen extends ConsumerWidget {
  const BulkMilkEntryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDate = ref.watch(milkSelectedDateProvider);
    final yesterday = selectedDate.subtract(const Duration(days: 1));

    final animalsAsync = ref.watch(milkingAnimalsProvider);
    final todayEntriesAsync = ref.watch(milkEntriesForDateProvider(selectedDate));
    final yesterdayEntriesAsync = ref.watch(milkEntriesForDateProvider(yesterday));
    final collectiveAsync = ref.watch(milkCollectiveEntryForDateProvider(selectedDate));

    return Scaffold(
      backgroundColor: AppColors.appBg,
      appBar: AppBar(title: Text(AppStrings.milkEntry)),
      body: Column(
        children: [
          const MilkDateSelector(),
          Expanded(
            child: animalsAsync.when(
              data: (animals) => todayEntriesAsync.when(
                data: (todayEntries) => yesterdayEntriesAsync.when(
                  data: (yesterdayEntries) => collectiveAsync.when(
                    data: (existingCollective) => animals.isEmpty
                        ? EmptyStateView(
                            message: AppStrings.noMilkingAnimals,
                            icon: Icons.pets_outlined,
                          )
                        : _BulkEntryBody(
                            // Forces a fresh State (fresh controllers) whenever
                            // the date changes -- reusing old controllers
                            // across a date switch would show stale values.
                            key: ValueKey(MilkEntry.dateOnly(selectedDate)),
                            date: selectedDate,
                            animals: animals,
                            existingEntries: todayEntries,
                            yesterdayEntries: yesterdayEntries,
                            existingCollective: existingCollective,
                          ),
                    loading: () => const BulkEntrySkeleton(),
                    error: (_, _) => ErrorStateView(
                      onRetry: () => ref.invalidate(milkCollectiveEntryForDateProvider(selectedDate)),
                    ),
                  ),
                  loading: () => const BulkEntrySkeleton(),
                  error: (_, _) => ErrorStateView(
                    onRetry: () => ref.invalidate(milkEntriesForDateProvider(yesterday)),
                  ),
                ),
                loading: () => const BulkEntrySkeleton(),
                error: (_, _) => ErrorStateView(
                  onRetry: () => ref.invalidate(milkEntriesForDateProvider(selectedDate)),
                ),
              ),
              loading: () => const BulkEntrySkeleton(),
              error: (_, _) => ErrorStateView(
                onRetry: () => ref.invalidate(milkingAnimalsProvider),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _fmtInput(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

MilkEntry? _findEntry(List<MilkEntry> entries, String animalId) {
  for (final entry in entries) {
    if (entry.animalId == animalId) return entry;
  }
  return null;
}

_RowControllers _rowControllersFor(MilkEntry? existing) {
  return _RowControllers(
    morningQty: existing?.morningQty,
    eveningQty: existing?.eveningQty,
    afternoonQty: existing?.afternoonQty,
  );
}

class _RowControllers {
  _RowControllers({double? morningQty, double? eveningQty, double? afternoonQty})
      : morning = TextEditingController(
          text: (morningQty != null && morningQty > 0) ? _fmtInput(morningQty) : '',
        ),
        evening = TextEditingController(
          text: (eveningQty != null && eveningQty > 0) ? _fmtInput(eveningQty) : '',
        ),
        afternoon = TextEditingController(
          text: (afternoonQty != null && afternoonQty > 0) ? _fmtInput(afternoonQty) : '',
        );

  final TextEditingController morning;
  final TextEditingController evening;
  final TextEditingController afternoon;

  double get morningVal => double.tryParse(morning.text.trim()) ?? 0;
  double get eveningVal => double.tryParse(evening.text.trim()) ?? 0;
  double get afternoonVal => double.tryParse(afternoon.text.trim()) ?? 0;
  double get total => morningVal + eveningVal + afternoonVal;

  bool get isTouched =>
      morning.text.trim().isNotEmpty ||
      evening.text.trim().isNotEmpty ||
      afternoon.text.trim().isNotEmpty;

  void dispose() {
    morning.dispose();
    evening.dispose();
    afternoon.dispose();
  }
}

class _BulkEntryBody extends ConsumerStatefulWidget {
  const _BulkEntryBody({
    required this.date,
    required this.animals,
    required this.existingEntries,
    required this.yesterdayEntries,
    required this.existingCollective,
    super.key,
  });

  final DateTime date;
  final List<Animal> animals;
  final List<MilkEntry> existingEntries;
  final List<MilkEntry> yesterdayEntries;
  final MilkCollectiveEntry? existingCollective;

  @override
  ConsumerState<_BulkEntryBody> createState() => _BulkEntryBodyState();
}

class _BulkEntryBodyState extends ConsumerState<_BulkEntryBody> {
  late final Map<String, _RowControllers> _controllers;
  late final _RowControllers _collectiveControllers;
  bool _showAfternoon = false;

  @override
  void initState() {
    super.initState();
    _controllers = {
      for (final animal in widget.animals)
        animal.id: _rowControllersFor(_findEntry(widget.existingEntries, animal.id)),
    };
    final existingCollective = widget.existingCollective;
    _collectiveControllers = _RowControllers(
      morningQty: existingCollective?.morningQty,
      eveningQty: existingCollective?.eveningQty,
      afternoonQty: existingCollective?.afternoonQty,
    );
    _showAfternoon = widget.existingEntries.any((e) => e.afternoonQty > 0) ||
        (existingCollective?.afternoonQty ?? 0) > 0;
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    _collectiveControllers.dispose();
    super.dispose();
  }

  double get _totalToday =>
      _controllers.values.fold(0.0, (sum, c) => sum + c.total) + _collectiveControllers.total;
  int get _enteredCount => _controllers.values.where((c) => c.isTouched).length;

  Future<void> _save() async {
    final rows = <MapEntry<Animal, _RowControllers>>[
      for (final animal in widget.animals)
        if (_controllers[animal.id]!.isTouched) MapEntry(animal, _controllers[animal.id]!),
    ];

    if (rows.isEmpty && !_collectiveControllers.isTouched) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.noEntriesToSave),
          backgroundColor: AppColors.warningOrange,
        ),
      );
      return;
    }

    final oversized = rows.any(
      (r) => r.value.morningVal > 60 || r.value.eveningVal > 60 || r.value.afternoonVal > 60,
    );
    if (oversized) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(AppStrings.unusualQuantityTitle),
          content: Text(AppStrings.unusualQuantityBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(AppStrings.cancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.warningOrange),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(AppStrings.continueAnyway),
            ),
          ],
        ),
      );
      if (proceed != true) return;
    }

    final farmId = widget.animals.first.farmId;
    final writeMaps = [
      for (final row in rows)
        MilkEntry.writeMap(
          farmId: farmId,
          animalId: row.key.id,
          entryDate: widget.date,
          morningQty: row.value.morningVal,
          eveningQty: row.value.eveningVal,
          afternoonQty: _showAfternoon ? row.value.afternoonVal : 0,
        ),
    ];
    final collectiveWriteMap = _collectiveControllers.isTouched
        ? MilkCollectiveEntry.writeMap(
            farmId: farmId,
            entryDate: widget.date,
            morningQty: _collectiveControllers.morningVal,
            eveningQty: _collectiveControllers.eveningVal,
            afternoonQty: _showAfternoon ? _collectiveControllers.afternoonVal : 0,
          )
        : null;

    await ref
        .read(bulkMilkEntryControllerProvider.notifier)
        .saveAll(writeMaps, collectiveWriteMap: collectiveWriteMap);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<BulkMilkSaveState>(bulkMilkEntryControllerProvider, (previous, next) {
      if (next.status == BulkMilkSaveStatus.success &&
          previous?.status != BulkMilkSaveStatus.success) {
        ref.invalidate(milkEntriesForDateProvider(widget.date));
        ref.invalidate(milkCollectiveEntryForDateProvider(widget.date));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppStrings.milkEntriesSaved),
            backgroundColor: AppColors.primaryDarkGreen,
          ),
        );
        Navigator.of(context).maybePop();
      } else if (next.errorMessage != null && next.errorMessage != previous?.errorMessage) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(next.errorMessage!), backgroundColor: AppColors.expenseRed),
        );
      }
    });

    final saveState = ref.watch(bulkMilkEntryControllerProvider);

    return Column(
      children: [
        Expanded(
          // Single scroll region: the toggle/summary/collective-card block
          // scrolls away together with the per-animal list below it, instead
          // of sitting in a fixed area that starved the list of space. Only
          // the date selector above (outside this widget) and the save
          // button below stay pinned.
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(AppStrings.includeAfternoonMilk, style: AppTextStyles.caption),
                      const SizedBox(width: 8),
                      Switch(
                        value: _showAfternoon,
                        activeThumbColor: AppColors.primaryGreen,
                        onChanged: (v) => setState(() => _showAfternoon = v),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: MilkSummaryStrip(
                  totalToday: _totalToday,
                  enteredCount: _enteredCount,
                  remainingCount: widget.animals.length - _enteredCount,
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: CollectiveMilkEntryCard(
                    morningController: _collectiveControllers.morning,
                    eveningController: _collectiveControllers.evening,
                    afternoonController: _collectiveControllers.afternoon,
                    showAfternoon: _showAfternoon,
                    rowTotal: _collectiveControllers.total,
                    onChanged: () => setState(() {}),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                sliver: SliverList.builder(
                  itemCount: widget.animals.length,
                  itemBuilder: (context, index) {
                    final animal = widget.animals[index];
                    final controllers = _controllers[animal.id]!;
                    final yesterdayEntry = _findEntry(widget.yesterdayEntries, animal.id);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: MilkEntryRow(
                        animal: animal,
                        morningController: controllers.morning,
                        eveningController: controllers.evening,
                        afternoonController: controllers.afternoon,
                        showAfternoon: _showAfternoon,
                        rowTotal: controllers.total,
                        yesterdayTotal: yesterdayEntry?.totalQty,
                        onChanged: () => setState(() {}),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: saveState.isSaving ? null : _save,
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryGreen),
              child: saveState.isSaving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.white),
                    )
                  : Text(AppStrings.save, style: AppTextStyles.button),
            ),
          ),
        ),
      ],
    );
  }
}
