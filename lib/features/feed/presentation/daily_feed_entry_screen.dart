import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/error_state_view.dart';
import '../../animals/domain/animal.dart';
import '../domain/feed_entry.dart';
import '../domain/feed_rate.dart';
import 'providers/bulk_feed_entry_controller.dart';
import 'providers/feed_providers.dart';
import 'widgets/feed_animal_tile.dart';
import 'widgets/feed_date_selector.dart';
import 'widgets/feed_entry_skeleton.dart';
import 'widgets/feed_summary_strip.dart';

class DailyFeedEntryScreen extends ConsumerWidget {
  const DailyFeedEntryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDate = ref.watch(feedSelectedDateProvider);

    final animalsAsync = ref.watch(activeFeedAnimalsProvider);
    final ratesAsync = ref.watch(feedActiveRatesProvider);
    final entriesAsync = ref.watch(feedEntriesForDateProvider(selectedDate));

    return Scaffold(
      backgroundColor: AppColors.appBg,
      appBar: AppBar(
        title: Text(AppStrings.feedEntryTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune_rounded),
            tooltip: AppStrings.feedRatesTitle,
            onPressed: () => context.push('/feed/rates'),
          ),
        ],
      ),
      body: Column(
        children: [
          const FeedDateSelector(),
          Expanded(
            child: animalsAsync.when(
              data: (animals) => ratesAsync.when(
                data: (rates) => entriesAsync.when(
                  data: (entries) => animals.isEmpty
                      ? EmptyStateView(message: AppStrings.noActiveAnimals, icon: Icons.pets_outlined)
                      : _FeedEntryBody(
                          // Forces a fresh State (fresh controllers) whenever
                          // the date changes -- reusing old controllers
                          // across a date switch would show stale values.
                          key: ValueKey(FeedEntry.dateOnly(selectedDate)),
                          date: selectedDate,
                          animals: animals,
                          rates: rates,
                          existingEntries: entries,
                        ),
                  loading: () => const FeedEntrySkeleton(),
                  error: (_, _) => ErrorStateView(
                    onRetry: () => ref.invalidate(feedEntriesForDateProvider(selectedDate)),
                  ),
                ),
                loading: () => const FeedEntrySkeleton(),
                error: (_, _) => ErrorStateView(onRetry: () => ref.invalidate(feedActiveRatesProvider)),
              ),
              loading: () => const FeedEntrySkeleton(),
              error: (_, _) => ErrorStateView(onRetry: () => ref.invalidate(activeFeedAnimalsProvider)),
            ),
          ),
        ],
      ),
    );
  }
}

String _fmtInput(double v) {
  var s = v.toStringAsFixed(2);
  if (s.contains('.')) {
    s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  }
  return s;
}

FeedEntry? _findEntry(List<FeedEntry> entries, String animalId, String itemKey) {
  for (final entry in entries) {
    if (entry.animalId == animalId && entry.itemKey == itemKey) return entry;
  }
  return null;
}

class _FeedEntryBody extends ConsumerStatefulWidget {
  const _FeedEntryBody({
    required this.date,
    required this.animals,
    required this.rates,
    required this.existingEntries,
    super.key,
  });

  final DateTime date;
  final List<Animal> animals;
  final List<FeedRate> rates;
  final List<FeedEntry> existingEntries;

  @override
  ConsumerState<_FeedEntryBody> createState() => _FeedEntryBodyState();
}

class _FeedEntryBodyState extends ConsumerState<_FeedEntryBody> {
  late final Map<String, Map<String, FeedItemControllers>> _controllers;
  final Set<String> _expandedIds = {};

  @override
  void initState() {
    super.initState();
    _controllers = {
      for (final animal in widget.animals)
        animal.id: {
          for (final rate in widget.rates)
            rate.itemKey: _buildControllers(animal.id, rate),
        },
    };
  }

  FeedItemControllers _buildControllers(String animalId, FeedRate rate) {
    final existing = _findEntry(widget.existingEntries, animalId, rate.itemKey);
    if (existing != null) {
      return FeedItemControllers(
        quantityText: _fmtInput(existing.quantity),
        rateText: _fmtInput(existing.ratePerUnit),
      );
    }
    // Pooled items (Wanda/Silage) are only ever written by the nightly
    // automation -- never prefill from feed_rates.ratePerUnit here, since
    // that value is the farm-wide TOTAL, not this animal's share. If the
    // automation hasn't run yet for this date, this correctly shows 0.
    if (rate.isPooled) {
      return FeedItemControllers();
    }
    if (rate.isFixedDose) {
      return FeedItemControllers(
        quantityText: _fmtInput(rate.defaultQty),
        rateText: _fmtInput(rate.ratePerUnit),
      );
    }
    return FeedItemControllers();
  }

  @override
  void dispose() {
    for (final itemMap in _controllers.values) {
      for (final controller in itemMap.values) {
        controller.dispose();
      }
    }
    super.dispose();
  }

  double get _totalCostToday => _controllers.values
      .expand((itemMap) => itemMap.values)
      .fold(0.0, (sum, c) => sum + c.cost);

  int get _enteredCount =>
      _controllers.values.where((itemMap) => itemMap.values.any((c) => c.isTouched)).length;

  void _applyDefaultsToAll() {
    setState(() {
      for (final itemMap in _controllers.values) {
        for (final rate in widget.rates) {
          if (!rate.isFixedDose || rate.isPooled) continue;
          final c = itemMap[rate.itemKey]!;
          c.quantity.text = _fmtInput(rate.defaultQty);
          c.rate.text = _fmtInput(rate.ratePerUnit);
        }
      }
    });
  }

  Future<void> _save() async {
    final farmId = widget.animals.first.farmId;
    final writeMaps = <Map<String, dynamic>>[];
    var maxRowCost = 0.0;

    for (final animal in widget.animals) {
      final itemMap = _controllers[animal.id]!;
      for (final rate in widget.rates) {
        if (rate.isPooled) continue; // written only by generate_daily_feed_costs()
        final c = itemMap[rate.itemKey]!;
        if (!c.isTouched) continue;
        if (c.cost > maxRowCost) maxRowCost = c.cost;
        writeMaps.add(FeedEntry.writeMap(
          farmId: farmId,
          animalId: animal.id,
          feedDate: widget.date,
          itemKey: rate.itemKey,
          quantity: c.qtyVal,
          ratePerUnit: c.rateVal,
        ));
      }
    }

    if (writeMaps.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.noEntriesToSave),
          backgroundColor: AppColors.warningOrange,
        ),
      );
      return;
    }

    if (maxRowCost > 5000) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(AppStrings.unusualCostTitle),
          content: Text(AppStrings.unusualCostBody),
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

    await ref.read(bulkFeedEntryControllerProvider.notifier).saveAll(writeMaps);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<BulkFeedSaveState>(bulkFeedEntryControllerProvider, (previous, next) {
      if (next.status == BulkFeedSaveStatus.success &&
          previous?.status != BulkFeedSaveStatus.success) {
        ref.invalidate(feedEntriesForDateProvider(widget.date));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppStrings.feedEntriesSaved),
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

    final saveState = ref.watch(bulkFeedEntryControllerProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton.icon(
              onPressed: _applyDefaultsToAll,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryGreen,
                side: const BorderSide(color: AppColors.primaryGreen),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              ),
              icon: const Icon(Icons.done_all_rounded, size: 20),
              label: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  AppStrings.applyDefaultsToAll,
                  style: AppTextStyles.button.copyWith(color: AppColors.primaryGreen),
                  overflow: TextOverflow.visible,
                  softWrap: false,
                ),
              ),
            ),
          ),
        ),
        FeedSummaryStrip(
          totalCostToday: _totalCostToday,
          enteredCount: _enteredCount,
          remainingCount: widget.animals.length - _enteredCount,
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            itemCount: widget.animals.length,
            separatorBuilder: (context, index) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final animal = widget.animals[index];
              return FeedAnimalTile(
                animal: animal,
                rates: widget.rates,
                itemControllers: _controllers[animal.id]!,
                isExpanded: _expandedIds.contains(animal.id),
                onToggleExpanded: () => setState(() {
                  if (!_expandedIds.remove(animal.id)) _expandedIds.add(animal.id);
                }),
                onChanged: () => setState(() {}),
              );
            },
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
