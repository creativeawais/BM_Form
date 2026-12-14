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
import '../../animals/presentation/providers/animal_providers.dart';
import '../../dashboard/domain/date_range.dart';
import '../../dashboard/presentation/widgets/date_filter_bar.dart';
import '../domain/treatment.dart';
import '../domain/treatment_filters.dart';
import 'providers/treatment_list_state.dart';
import 'providers/treatment_providers.dart';
import 'treatment_display.dart';
import 'widgets/treatment_filter_sheet.dart';

class TreatmentsListScreen extends ConsumerStatefulWidget {
  const TreatmentsListScreen({super.key});

  @override
  ConsumerState<TreatmentsListScreen> createState() => _TreatmentsListScreenState();
}

class _TreatmentsListScreenState extends ConsumerState<TreatmentsListScreen> {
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
    final nearBottom = _scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200;
    if (nearBottom) {
      ref.read(treatmentListProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateRange = ref.watch(treatmentsDateRangeProvider);
    final filters = ref.watch(treatmentFiltersProvider);
    final state = ref.watch(treatmentListProvider);

    return Scaffold(
      backgroundColor: AppColors.appBg,
      appBar: AppBar(title: Text(AppStrings.treatment)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: DateFilterBar(
              selected: dateRange,
              onPresetSelected: (preset) => ref.read(treatmentsDateRangeProvider.notifier).state = DashboardDateRange.forPreset(preset),
              onCustomRangeSelected: (range) => ref.read(treatmentsDateRangeProvider.notifier).state = range,
            ),
          ),
          const _SummaryCard(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: [
                OutlinedButton.icon(
                  onPressed: () => showTreatmentFilterSheet(context),
                  icon: const Icon(Icons.filter_list_rounded, size: 18),
                  label: Text(filters.isEmpty ? AppStrings.filterTitle : '${AppStrings.filterTitle} •'),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primaryGreen,
              onRefresh: () => ref.read(treatmentListProvider.notifier).refresh(),
              child: _buildBody(state),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primaryGreen,
        onPressed: () => context.push('/treatments/add'),
        child: const Icon(Icons.add_rounded, color: AppColors.white),
      ),
    );
  }

  Widget _buildBody(TreatmentListState state) {
    if (state.isLoading && state.items.isEmpty) {
      return ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: 6,
        separatorBuilder: (context, index) => const SizedBox(height: 10),
        itemBuilder: (context, index) => const SkeletonBox(height: 84, borderRadius: 16),
      );
    }
    if (state.error != null && state.items.isEmpty) {
      return ErrorStateView(onRetry: () => ref.read(treatmentListProvider.notifier).refresh());
    }
    if (state.items.isEmpty) {
      return ListView(
        controller: _scrollController,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 60),
            child: EmptyStateView(message: AppStrings.noRecordsYet, icon: Icons.healing_outlined),
          ),
        ],
      );
    }

    return ListView.separated(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      itemCount: state.items.length + (state.hasMore ? 1 : 0),
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        if (index >= state.items.length) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.2, color: AppColors.primaryGreen)),
            ),
          );
        }
        return _TreatmentRow(treatment: state.items[index]);
      },
    );
  }
}

class _SummaryCard extends ConsumerWidget {
  const _SummaryCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final treatmentsAsync = ref.watch(treatmentRangeAmountsProvider);
    final filters = ref.watch(treatmentFiltersProvider);
    final isFiltered = !filters.isEmpty;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
      child: treatmentsAsync.when(
        data: (treatments) {
          final totalCost = treatments.fold(0.0, (sum, t) => sum + t.totalCost);
          final underTreatment = treatments
              .where((t) => t.recoveryStatus == 'ongoing' || t.recoveryStatus == 'critical')
              .map((t) => t.animalId)
              .toSet()
              .length;

          return Card(
            color: AppColors.lightGreenBg,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (isFiltered) ...[
                        Text(AppStrings.filteredLabel, style: AppTextStyles.caption.copyWith(color: AppColors.warningOrange)),
                        const SizedBox(width: 6),
                      ],
                      Text(AppStrings.totalCostLabel, style: AppTextStyles.caption),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    AppNumberFormat.precise(totalCost),
                    textDirection: TextDirection.ltr,
                    style: AppTextStyles.h1.copyWith(color: AppColors.expenseRed),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: _Stat(label: AppStrings.totalTreatments, value: AppNumberFormat.count(treatments.length))),
                      Expanded(child: _Stat(label: AppStrings.underTreatmentAnimals, value: AppNumberFormat.count(underTreatment))),
                    ],
                  ),
                  if (isFiltered)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () => ref.read(treatmentFiltersProvider.notifier).state = const TreatmentFilters(),
                        icon: const Icon(Icons.close_rounded, size: 16),
                        label: Text(AppStrings.removeFilters),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
        loading: () => const SkeletonBox(height: 130, borderRadius: 16),
        error: (_, _) => const SizedBox.shrink(),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, textDirection: TextDirection.ltr, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 2),
        Text(label, style: AppTextStyles.caption, textAlign: TextAlign.center),
      ],
    );
  }
}

class _TreatmentRow extends ConsumerWidget {
  const _TreatmentRow({required this.treatment});

  final Treatment treatment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final animalAsync = ref.watch(animalByIdProvider(treatment.animalId));
    final animalName = animalAsync.valueOrNull?.displayName ?? '';

    return Card(
      child: ListTile(
        onTap: () => context.push('/treatments/${treatment.id}/edit'),
        title: Text(animalName, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600), textAlign: TextAlign.right),
        subtitle: Text(
          '${DateFormat('d MMMM yyyy', 'ur').format(treatment.treatmentDate)} • ${treatment.problem ?? ''}',
          style: AppTextStyles.caption,
          textAlign: TextAlign.right,
        ),
        trailing: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              AppNumberFormat.precise(treatment.totalCost),
              textDirection: TextDirection.ltr,
              style: AppTextStyles.title.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: TreatmentDisplay.recoveryStatusColor(treatment.recoveryStatus).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                TreatmentDisplay.recoveryStatusLabel(treatment.recoveryStatus),
                style: AppTextStyles.caption.copyWith(
                  color: TreatmentDisplay.recoveryStatusColor(treatment.recoveryStatus),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
