import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/app_number_format.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/error_state_view.dart';
import '../../../core/widgets/skeleton_box.dart';
import '../../animals/presentation/providers/animal_providers.dart';
import '../domain/vaccination.dart';
import 'providers/vaccination_history_state.dart';
import 'providers/vaccination_providers.dart';
import 'widgets/add_vaccination_sheet.dart';

class VaccinationsListScreen extends StatelessWidget {
  const VaccinationsListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.appBg,
        appBar: AppBar(
          title: Text(AppStrings.vaccination),
          bottom: TabBar(
            labelColor: AppColors.primaryGreen,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.primaryGreen,
            tabs: [
              Tab(text: AppStrings.upcomingTab),
              Tab(text: AppStrings.completedTab),
            ],
          ),
        ),
        body: const TabBarView(children: [_UpcomingTab(), _HistoryTab()]),
        floatingActionButton: FloatingActionButton(
          backgroundColor: AppColors.primaryGreen,
          onPressed: () => showAddVaccinationSheet(context),
          child: const Icon(Icons.add_rounded, color: AppColors.white),
        ),
      ),
    );
  }
}

class _UpcomingTab extends ConsumerWidget {
  const _UpcomingTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final upcomingAsync = ref.watch(upcomingVaccinationsProvider);

    return RefreshIndicator(
      color: AppColors.primaryGreen,
      onRefresh: () async => ref.invalidate(upcomingVaccinationsProvider),
      child: upcomingAsync.when(
        data: (vaccinations) {
          if (vaccinations.isEmpty) {
            return ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 60),
                  child: EmptyStateView(message: AppStrings.noUpcomingVaccinations, icon: Icons.vaccines_outlined),
                ),
              ],
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: vaccinations.length,
            separatorBuilder: (context, index) => const SizedBox(height: 8),
            itemBuilder: (context, index) => _VaccinationRow(vaccination: vaccinations[index], showDaysRemaining: true),
          );
        },
        loading: () => ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: 6,
          separatorBuilder: (context, index) => const SizedBox(height: 8),
          itemBuilder: (context, index) => const SkeletonBox(height: 74, borderRadius: 16),
        ),
        error: (_, _) => ErrorStateView(onRetry: () => ref.invalidate(upcomingVaccinationsProvider)),
      ),
    );
  }
}

class _HistoryTab extends ConsumerStatefulWidget {
  const _HistoryTab();

  @override
  ConsumerState<_HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends ConsumerState<_HistoryTab> {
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
      ref.read(vaccinationHistoryProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(vaccinationHistoryProvider);

    return RefreshIndicator(
      color: AppColors.primaryGreen,
      onRefresh: () => ref.read(vaccinationHistoryProvider.notifier).refresh(),
      child: _buildBody(state),
    );
  }

  Widget _buildBody(VaccinationHistoryState state) {
    if (state.isLoading && state.items.isEmpty) {
      return ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: 6,
        separatorBuilder: (context, index) => const SizedBox(height: 8),
        itemBuilder: (context, index) => const SkeletonBox(height: 74, borderRadius: 16),
      );
    }
    if (state.error != null && state.items.isEmpty) {
      return ErrorStateView(onRetry: () => ref.read(vaccinationHistoryProvider.notifier).refresh());
    }
    if (state.items.isEmpty) {
      return ListView(
        controller: _scrollController,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 60),
            child: EmptyStateView(message: AppStrings.noRecordsYet, icon: Icons.vaccines_outlined),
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
        return _VaccinationRow(vaccination: state.items[index], showDaysRemaining: false);
      },
    );
  }
}

class _VaccinationRow extends ConsumerWidget {
  const _VaccinationRow({required this.vaccination, required this.showDaysRemaining});

  final Vaccination vaccination;
  final bool showDaysRemaining;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final animalAsync = ref.watch(animalByIdProvider(vaccination.animalId));
    final animalName = animalAsync.valueOrNull?.displayName ?? '';
    final daysLeft = vaccination.nextVaccinationDate?.difference(DateTime.now()).inDays;

    return Card(
      child: ListTile(
        onTap: () => showAddVaccinationSheet(context, existing: vaccination),
        title: Text(animalName, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600), textAlign: TextAlign.right),
        subtitle: Text(
          '${vaccination.vaccineName} • ${DateFormat('d MMMM yyyy', 'ur').format(vaccination.vaccinationDate)}',
          style: AppTextStyles.caption,
          textAlign: TextAlign.right,
        ),
        trailing: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              AppNumberFormat.precise(vaccination.cost),
              textDirection: TextDirection.ltr,
              style: AppTextStyles.title.copyWith(fontWeight: FontWeight.w800),
            ),
            if (showDaysRemaining && daysLeft != null)
              Text(
                '$daysLeft ${AppStrings.daysRemaining}',
                style: AppTextStyles.caption.copyWith(
                  color: daysLeft <= 7 ? AppColors.warningOrange : AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
                textDirection: TextDirection.ltr,
              ),
          ],
        ),
      ),
    );
  }
}
