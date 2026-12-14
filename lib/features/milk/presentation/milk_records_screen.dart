import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/app_number_format.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/error_state_view.dart';
import '../../../core/widgets/section_heading.dart';
import '../../animals/domain/animal.dart';
import '../../animals/presentation/widgets/animal_avatar.dart';
import '../domain/milk_animal_stats.dart';
import '../domain/milk_collective_entry.dart';
import '../domain/milk_entry.dart';
import 'providers/milk_history_state.dart';
import 'providers/milk_providers.dart';
import 'widgets/bulk_entry_skeleton.dart';
import 'widgets/milk_date_selector.dart';
import 'widgets/milk_history_row.dart';
import 'widgets/single_milk_entry_sheet.dart';

class MilkRecordsScreen extends StatelessWidget {
  const MilkRecordsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.appBg,
        appBar: AppBar(
          title: Text(AppStrings.milkRecord),
          bottom: TabBar(
            labelColor: AppColors.primaryGreen,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.primaryGreen,
            tabs: [
              Tab(text: AppStrings.dailyTab),
              Tab(text: AppStrings.byAnimalTab),
            ],
          ),
        ),
        body: const TabBarView(
          children: [_DailyTab(), _ByAnimalTab()],
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: AppColors.primaryGreen,
          onPressed: () => context.push('/milk/add'),
          icon: const Icon(Icons.add_rounded, color: AppColors.white),
          label: Text(AppStrings.milkEntry, style: AppTextStyles.button),
        ),
      ),
    );
  }
}

class _DailyTab extends ConsumerWidget {
  const _DailyTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final date = ref.watch(milkSelectedDateProvider);
    final entriesAsync = ref.watch(milkEntriesForDateProvider(date));
    final milkingAnimalsAsync = ref.watch(milkingAnimalsProvider);
    final collectiveAsync = ref.watch(milkCollectiveEntryForDateProvider(date));

    return Column(
      children: [
        const MilkDateSelector(),
        Expanded(
          child: RefreshIndicator(
            color: AppColors.primaryGreen,
            onRefresh: () async {
              ref.invalidate(milkEntriesForDateProvider(date));
              ref.invalidate(milkingAnimalsProvider);
              ref.invalidate(milkCollectiveEntryForDateProvider(date));
            },
            child: entriesAsync.when(
              data: (entries) => milkingAnimalsAsync.when(
                data: (animals) => collectiveAsync.when(
                  data: (collective) =>
                      _DailyContent(entries: entries, milkingAnimals: animals, collective: collective),
                  loading: () => const BulkEntrySkeleton(),
                  error: (_, _) => ErrorStateView(
                    onRetry: () => ref.invalidate(milkCollectiveEntryForDateProvider(date)),
                  ),
                ),
                loading: () => const BulkEntrySkeleton(),
                error: (_, _) =>
                    ErrorStateView(onRetry: () => ref.invalidate(milkingAnimalsProvider)),
              ),
              loading: () => const BulkEntrySkeleton(),
              error: (_, _) =>
                  ErrorStateView(onRetry: () => ref.invalidate(milkEntriesForDateProvider(date))),
            ),
          ),
        ),
      ],
    );
  }
}

class _DailyContent extends StatelessWidget {
  const _DailyContent({required this.entries, required this.milkingAnimals, required this.collective});

  final List<MilkEntry> entries;
  final List<Animal> milkingAnimals;
  final MilkCollectiveEntry? collective;

  @override
  Widget build(BuildContext context) {
    if (milkingAnimals.isEmpty) {
      return EmptyStateView(message: AppStrings.noMilkingAnimals, icon: Icons.pets_outlined);
    }

    final animalById = {for (final a in milkingAnimals) a.id: a};
    final enteredIds = entries.map((e) => e.animalId).toSet();
    final missing = milkingAnimals.where((a) => !enteredIds.contains(a.id)).toList();
    final dayTotal = entries.fold(0.0, (sum, e) => sum + e.totalQty) + (collective?.totalQty ?? 0);

    return ListView(
      // Extra bottom padding so the floating دودھ درج کریں button doesn't
      // cover the last card (the missing-animals CTA in particular).
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        Card(
          color: AppColors.lightGreenBg,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(AppStrings.farmTotalForDay, style: AppTextStyles.caption),
                const SizedBox(height: 6),
                Text(
                  AppNumberFormat.quantity(dayTotal),
                  textDirection: TextDirection.ltr,
                  style: AppTextStyles.h1.copyWith(color: AppColors.primaryDarkGreen),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (collective != null && collective!.totalQty > 0)
          Card(
            color: AppColors.lightGreenBg,
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              onTap: () => context.push('/milk/add'),
              leading: const CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.white,
                child: Icon(Icons.groups_outlined, color: AppColors.primaryDarkGreen),
              ),
              title: Text(
                AppStrings.collectiveEntryLabel,
                style: AppTextStyles.body,
                textAlign: TextAlign.right,
              ),
              subtitle: Text(
                '${AppStrings.morning} ${AppNumberFormat.quantity(collective!.morningQty)}   '
                '${AppStrings.evening} ${AppNumberFormat.quantity(collective!.eveningQty)}',
                style: AppTextStyles.caption,
                textAlign: TextAlign.right,
              ),
              trailing: Text(
                AppNumberFormat.quantity(collective!.totalQty),
                textDirection: TextDirection.ltr,
                style: AppTextStyles.title.copyWith(
                  color: AppColors.primaryGreen,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        if (entries.isEmpty && (collective == null || collective!.totalQty <= 0))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: EmptyStateView(
              message: AppStrings.noRecordsForDay,
              icon: Icons.water_drop_outlined,
            ),
          )
        else
          for (final entry in entries)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                onTap: () => showSingleMilkEntrySheet(
                  context,
                  entry: entry,
                  animal: animalById[entry.animalId],
                ),
                leading: AnimalAvatar(
                  imagePath: animalById[entry.animalId]?.imagePath,
                  updatedAt: animalById[entry.animalId]?.updatedAt,
                  size: 40,
                ),
                title: Text(
                  animalById[entry.animalId]?.displayName ?? entry.animalId,
                  style: AppTextStyles.body,
                  textAlign: TextAlign.right,
                ),
                subtitle: Text(
                  '${AppStrings.morning} ${AppNumberFormat.quantity(entry.morningQty)}   '
                  '${AppStrings.evening} ${AppNumberFormat.quantity(entry.eveningQty)}',
                  style: AppTextStyles.caption,
                  textAlign: TextAlign.right,
                ),
                trailing: Text(
                  AppNumberFormat.quantity(entry.totalQty),
                  textDirection: TextDirection.ltr,
                  style: AppTextStyles.title.copyWith(
                    color: AppColors.primaryGreen,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
        if (missing.isNotEmpty) ...[
          const SizedBox(height: 20),
          SectionHeading(title: AppStrings.missingAnimals, icon: Icons.warning_amber_rounded),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final animal in missing)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.warningOrange.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            animal.displayName,
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.warningOrange,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: () => context.push('/milk/add'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.warningOrange,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      ),
                      icon: const Icon(Icons.edit_outlined, color: AppColors.white, size: 20),
                      label: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text(
                          AppStrings.enterMissingEntries,
                          style: AppTextStyles.button,
                          overflow: TextOverflow.visible,
                          softWrap: false,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _ByAnimalTab extends ConsumerStatefulWidget {
  const _ByAnimalTab();

  @override
  ConsumerState<_ByAnimalTab> createState() => _ByAnimalTabState();
}

class _ByAnimalTabState extends ConsumerState<_ByAnimalTab> {
  String? _selectedAnimalId;

  @override
  Widget build(BuildContext context) {
    final animalsAsync = ref.watch(milkingAnimalsProvider);

    return animalsAsync.when(
      data: (animals) {
        if (animals.isEmpty) {
          return EmptyStateView(message: AppStrings.noMilkingAnimals, icon: Icons.pets_outlined);
        }
        final selectedId = _selectedAnimalId ?? animals.first.id;
        final selectedAnimal = animals.firstWhere(
          (a) => a.id == selectedId,
          orElse: () => animals.first,
        );

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: DropdownButtonFormField<String>(
                initialValue: selectedAnimal.id,
                decoration: InputDecoration(
                  labelText: AppStrings.selectAnimal,
                  filled: true,
                  fillColor: AppColors.white,
                ),
                items: [
                  for (final animal in animals)
                    DropdownMenuItem(
                      value: animal.id,
                      child: Text('${animal.displayName} (${animal.tagNumber})'),
                    ),
                ],
                onChanged: (id) => setState(() => _selectedAnimalId = id),
              ),
            ),
            Expanded(child: _AnimalHistoryList(animal: selectedAnimal)),
          ],
        );
      },
      loading: () => const BulkEntrySkeleton(),
      error: (_, _) => ErrorStateView(onRetry: () => ref.invalidate(milkingAnimalsProvider)),
    );
  }
}

class _AnimalHistoryList extends ConsumerStatefulWidget {
  const _AnimalHistoryList({required this.animal});

  final Animal animal;

  @override
  ConsumerState<_AnimalHistoryList> createState() => _AnimalHistoryListState();
}

class _AnimalHistoryListState extends ConsumerState<_AnimalHistoryList> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final nearBottom =
        _scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200;
    if (nearBottom) {
      ref.read(milkHistoryProvider(widget.animal.id).notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final historyState = ref.watch(milkHistoryProvider(widget.animal.id));
    final statsAsync = ref.watch(animalMilkStatsProvider(widget.animal.id));

    return RefreshIndicator(
      color: AppColors.primaryGreen,
      onRefresh: () async {
        await ref.read(milkHistoryProvider(widget.animal.id).notifier).refresh();
        ref.invalidate(animalMilkStatsProvider(widget.animal.id));
      },
      child: _buildBody(historyState, statsAsync),
    );
  }

  Widget _buildBody(MilkHistoryState state, AsyncValue<MilkAnimalStats> statsAsync) {
    if (state.isLoading && state.items.isEmpty) {
      return const BulkEntrySkeleton();
    }
    if (state.error != null && state.items.isEmpty) {
      return ErrorStateView(
        onRetry: () => ref.read(milkHistoryProvider(widget.animal.id).notifier).refresh(),
      );
    }
    if (state.items.isEmpty) {
      return ListView(
        controller: _scrollController,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: EmptyStateView(
              message: AppStrings.noRecordsYet,
              icon: Icons.water_drop_outlined,
            ),
          ),
        ],
      );
    }

    return ListView(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      children: [
        statsAsync.when(
          data: (stats) => MilkStatsHeader(stats: stats),
          loading: () => const SizedBox(height: 78),
          error: (_, _) => const SizedBox.shrink(),
        ),
        const SizedBox(height: 16),
        for (final entry in state.items) MilkHistoryRow(entry: entry),
        if (state.hasMore)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(strokeWidth: 2.2, color: AppColors.primaryGreen),
              ),
            ),
          ),
      ],
    );
  }
}
