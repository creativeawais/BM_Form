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
import '../../../core/widgets/section_heading.dart';
import '../../animals/domain/animal.dart';
import '../../animals/presentation/widgets/animal_avatar.dart';
import '../domain/animal_feed_cost_breakdown.dart';
import '../domain/feed_entry.dart';
import '../domain/feed_rate.dart';
import 'feed_item_display.dart';
import 'providers/feed_history_state.dart';
import 'providers/feed_providers.dart';
import 'widgets/feed_cost_breakdown_view.dart';
import 'widgets/feed_date_selector.dart';
import 'widgets/feed_entry_skeleton.dart';

class FeedRecordsScreen extends StatelessWidget {
  const FeedRecordsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.appBg,
        appBar: AppBar(
          title: Text(AppStrings.fodderAndFeed),
          actions: [
            IconButton(
              icon: const Icon(Icons.tune_rounded),
              tooltip: AppStrings.feedRatesTitle,
              onPressed: () => context.push('/feed/rates'),
            ),
          ],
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
        body: const TabBarView(children: [_DailyTab(), _ByAnimalTab()]),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: AppColors.primaryGreen,
          onPressed: () => context.push('/feed/entry'),
          icon: const Icon(Icons.add_rounded, color: AppColors.white),
          label: Text(AppStrings.feedEntryTitle, style: AppTextStyles.button),
        ),
      ),
    );
  }
}

class _DailyTab extends ConsumerWidget {
  const _DailyTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final date = ref.watch(feedSelectedDateProvider);
    final entriesAsync = ref.watch(feedEntriesForDateProvider(date));
    final animalsAsync = ref.watch(activeFeedAnimalsProvider);
    final ratesAsync = ref.watch(feedActiveRatesProvider);

    return Column(
      children: [
        const FeedDateSelector(),
        Expanded(
          child: RefreshIndicator(
            color: AppColors.primaryGreen,
            onRefresh: () async {
              ref.invalidate(feedEntriesForDateProvider(date));
              ref.invalidate(activeFeedAnimalsProvider);
            },
            child: entriesAsync.when(
              data: (entries) => animalsAsync.when(
                data: (animals) => ratesAsync.when(
                  data: (rates) => _DailyContent(entries: entries, activeAnimals: animals, rates: rates),
                  loading: () => const FeedEntrySkeleton(),
                  error: (_, _) => ErrorStateView(onRetry: () => ref.invalidate(feedActiveRatesProvider)),
                ),
                loading: () => const FeedEntrySkeleton(),
                error: (_, _) => ErrorStateView(onRetry: () => ref.invalidate(activeFeedAnimalsProvider)),
              ),
              loading: () => const FeedEntrySkeleton(),
              error: (_, _) =>
                  ErrorStateView(onRetry: () => ref.invalidate(feedEntriesForDateProvider(date))),
            ),
          ),
        ),
      ],
    );
  }
}

class _DailyContent extends StatelessWidget {
  const _DailyContent({required this.entries, required this.activeAnimals, required this.rates});

  final List<FeedEntry> entries;
  final List<Animal> activeAnimals;
  final List<FeedRate> rates;

  @override
  Widget build(BuildContext context) {
    if (activeAnimals.isEmpty) {
      return EmptyStateView(message: AppStrings.noActiveAnimals, icon: Icons.pets_outlined);
    }

    final nameByKey = {for (final r in rates) r.itemKey: r.itemNameUrdu};
    final animalById = {for (final a in activeAnimals) a.id: a};
    final enteredIds = entries.map((e) => e.animalId).toSet();
    final missing = activeAnimals.where((a) => !enteredIds.contains(a.id)).toList();
    final dayTotal = entries.fold(0.0, (sum, e) => sum + e.totalCost);

    final costByItem = <String, double>{};
    for (final e in entries) {
      costByItem[e.itemKey] = (costByItem[e.itemKey] ?? 0) + e.totalCost;
    }
    final itemKeys = FeedItemDisplay.sorted<String>(costByItem.keys.toList(), (k) => k);

    final totalByAnimal = <String, double>{};
    for (final e in entries) {
      totalByAnimal[e.animalId] = (totalByAnimal[e.animalId] ?? 0) + e.totalCost;
    }

    return ListView(
      // Extra bottom padding so the floating خوراک درج کریں button doesn't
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
                Text(AppStrings.farmTotalFeedCostForDay, style: AppTextStyles.caption),
                const SizedBox(height: 6),
                Text(
                  AppNumberFormat.precise(dayTotal),
                  textDirection: TextDirection.ltr,
                  style: AppTextStyles.h1.copyWith(color: AppColors.primaryDarkGreen),
                ),
                if (itemKeys.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Divider(color: AppColors.border),
                  const SizedBox(height: 8),
                  for (final key in itemKeys)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          Text(
                            AppNumberFormat.precise(costByItem[key]!),
                            textDirection: TextDirection.ltr,
                            style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const Spacer(),
                          Text(nameByKey[key] ?? key, style: AppTextStyles.caption),
                        ],
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (totalByAnimal.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: EmptyStateView(message: AppStrings.noFeedRecordsForDay, icon: Icons.grass_outlined),
          )
        else
          for (final entry in totalByAnimal.entries)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                onTap: () => context.push('/feed/entry'),
                leading: AnimalAvatar(
                  imagePath: animalById[entry.key]?.imagePath,
                  updatedAt: animalById[entry.key]?.updatedAt,
                  size: 40,
                ),
                title: Text(
                  animalById[entry.key]?.displayName ?? entry.key,
                  style: AppTextStyles.body,
                  textAlign: TextAlign.right,
                ),
                trailing: Text(
                  AppNumberFormat.precise(entry.value),
                  textDirection: TextDirection.ltr,
                  style: AppTextStyles.title.copyWith(
                    color: AppColors.warningOrange,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
        if (missing.isNotEmpty) ...[
          const SizedBox(height: 20),
          SectionHeading(title: AppStrings.missingFeedAnimals, icon: Icons.warning_amber_rounded),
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
                      onPressed: () => context.push('/feed/entry'),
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
    final animalsAsync = ref.watch(activeFeedAnimalsProvider);

    return animalsAsync.when(
      data: (animals) {
        if (animals.isEmpty) {
          return EmptyStateView(message: AppStrings.noActiveAnimals, icon: Icons.pets_outlined);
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
            Expanded(child: _AnimalFeedHistoryList(animal: selectedAnimal)),
          ],
        );
      },
      loading: () => const FeedEntrySkeleton(),
      error: (_, _) => ErrorStateView(onRetry: () => ref.invalidate(activeFeedAnimalsProvider)),
    );
  }
}

class _AnimalFeedHistoryList extends ConsumerStatefulWidget {
  const _AnimalFeedHistoryList({required this.animal});

  final Animal animal;

  @override
  ConsumerState<_AnimalFeedHistoryList> createState() => _AnimalFeedHistoryListState();
}

class _AnimalFeedHistoryListState extends ConsumerState<_AnimalFeedHistoryList> {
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
      ref.read(feedHistoryProvider(widget.animal.id).notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final historyState = ref.watch(feedHistoryProvider(widget.animal.id));
    final breakdownAsync = ref.watch(animalFeedCostBreakdownProvider(widget.animal.id));
    final ratesAsync = ref.watch(feedActiveRatesProvider);
    final nameByKey = {for (final r in ratesAsync.valueOrNull ?? const <FeedRate>[]) r.itemKey: r.itemNameUrdu};

    return RefreshIndicator(
      color: AppColors.primaryGreen,
      onRefresh: () async {
        await ref.read(feedHistoryProvider(widget.animal.id).notifier).refresh();
        ref.invalidate(animalFeedCostBreakdownProvider(widget.animal.id));
      },
      child: _buildBody(historyState, breakdownAsync, nameByKey),
    );
  }

  Widget _buildBody(
    FeedHistoryState state,
    AsyncValue<List<AnimalFeedCostBreakdown>> breakdownAsync,
    Map<String, String> nameByKey,
  ) {
    if (state.isLoading && state.items.isEmpty) {
      return const FeedEntrySkeleton();
    }
    if (state.error != null && state.items.isEmpty) {
      return ErrorStateView(
        onRetry: () => ref.read(feedHistoryProvider(widget.animal.id).notifier).refresh(),
      );
    }
    if (state.items.isEmpty) {
      return ListView(
        controller: _scrollController,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: EmptyStateView(message: AppStrings.noRecordsYet, icon: Icons.grass_outlined),
          ),
        ],
      );
    }

    // Pre-computed synchronously (not via a Builder side-effect) so the
    // date-header grouping is correct on the first pass -- state.items is
    // already ordered by feed_date desc from the repository.
    final historyWidgets = <Widget>[];
    DateTime? lastDate;
    for (final entry in state.items) {
      if (lastDate == null || !_isSameDay(lastDate, entry.feedDate)) {
        if (lastDate != null) historyWidgets.add(const SizedBox(height: 10));
        historyWidgets.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(
              DateFormat('d MMMM yyyy', 'ur').format(entry.feedDate),
              style: AppTextStyles.title,
              textAlign: TextAlign.right,
            ),
          ),
        );
        lastDate = entry.feedDate;
      }
      historyWidgets.add(
        _FeedHistoryItemRow(entry: entry, itemNameUrdu: nameByKey[entry.itemKey] ?? entry.itemKey),
      );
    }

    return ListView(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      children: [
        breakdownAsync.when(
          data: (breakdown) => FeedCostBreakdownView(breakdown: breakdown),
          loading: () => const SizedBox(height: 78),
          error: (_, _) => const SizedBox.shrink(),
        ),
        const SizedBox(height: 16),
        SectionHeading(title: AppStrings.itemBreakdown, icon: Icons.grass_outlined),
        const SizedBox(height: 12),
        ...historyWidgets,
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

  bool _isSameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
}

class _FeedHistoryItemRow extends StatelessWidget {
  const _FeedHistoryItemRow({required this.entry, required this.itemNameUrdu});

  final FeedEntry entry;
  final String itemNameUrdu;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '$itemNameUrdu — ${AppNumberFormat.quantity(entry.quantity)}',
                style: AppTextStyles.caption,
                textAlign: TextAlign.right,
              ),
            ),
            Text(
              AppNumberFormat.precise(entry.totalCost),
              textDirection: TextDirection.ltr,
              style: AppTextStyles.body.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.warningOrange,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
