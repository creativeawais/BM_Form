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
import '../domain/expense.dart';
import '../domain/expense_category.dart';
import '../domain/expense_filters.dart';
import 'expense_category_display.dart';
import 'providers/expense_list_state.dart';
import 'providers/expense_providers.dart';
import 'widgets/add_expense_sheet.dart';
import 'widgets/expense_filter_sheet.dart';

class ExpensesListScreen extends ConsumerWidget {
  const ExpensesListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dateRange = ref.watch(expensesDateRangeProvider);
    final filters = ref.watch(expenseFiltersProvider);

    return Scaffold(
      backgroundColor: AppColors.appBg,
      appBar: AppBar(
        title: Text(AppStrings.expenses),
        actions: [
          IconButton(
            icon: const Icon(Icons.category_outlined),
            tooltip: AppStrings.categoriesTitle,
            onPressed: () => context.push('/expenses/categories'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: DateFilterBar(
              selected: dateRange,
              onPresetSelected: (preset) =>
                  ref.read(expensesDateRangeProvider.notifier).state = DashboardDateRange.forPreset(preset),
              onCustomRangeSelected: (range) =>
                  ref.read(expensesDateRangeProvider.notifier).state = range,
            ),
          ),
          const _SummaryCard(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: [
                OutlinedButton.icon(
                  onPressed: () => showExpenseFilterSheet(context),
                  icon: const Icon(Icons.filter_list_rounded, size: 18),
                  label: Text(
                    filters.isEmpty ? AppStrings.filterTitle : '${AppStrings.filterTitle} •',
                  ),
                ),
              ],
            ),
          ),
          const Expanded(child: _ExpenseListView()),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primaryGreen,
        onPressed: () => showAddExpenseSheet(context),
        child: const Icon(Icons.add_rounded, color: AppColors.white),
      ),
    );
  }
}

class _SummaryCard extends ConsumerWidget {
  const _SummaryCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final amountsAsync = ref.watch(expenseRangeAmountsProvider);
    final categoriesAsync = ref.watch(allExpenseCategoriesProvider);
    final filters = ref.watch(expenseFiltersProvider);
    final isFiltered = !filters.isEmpty;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
      child: amountsAsync.when(
        data: (rows) {
          final total = rows.fold(0.0, (sum, r) => sum + r.$2);
          final byCategory = <String, double>{};
          for (final r in rows) {
            byCategory[r.$1] = (byCategory[r.$1] ?? 0) + r.$2;
          }
          final categories = categoriesAsync.valueOrNull ?? const <ExpenseCategory>[];
          final nameById = {for (final c in categories) c.id: c.nameUrdu};
          final sortedEntries = byCategory.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));

          return Card(
            color: AppColors.lightGreenBg,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (isFiltered) ...[
                            Text(
                              AppStrings.filteredLabel,
                              style: AppTextStyles.caption.copyWith(color: AppColors.warningOrange),
                            ),
                            const SizedBox(width: 6),
                          ],
                          Text(AppStrings.totalExpenses, style: AppTextStyles.caption),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppNumberFormat.precise(total),
                        textDirection: TextDirection.ltr,
                        style: AppTextStyles.h1.copyWith(color: AppColors.expenseRed),
                      ),
                      if (isFiltered)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: TextButton.icon(
                            onPressed: () => ref.read(expenseFiltersProvider.notifier).state =
                                const ExpenseFilters(),
                            icon: const Icon(Icons.close_rounded, size: 16),
                            label: Text(AppStrings.removeFilters),
                          ),
                        ),
                    ],
                  ),
                  if (sortedEntries.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    const Divider(color: AppColors.border),
                    const SizedBox(height: 6),
                    for (final entry in sortedEntries.take(6))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            Text(
                              AppNumberFormat.precise(entry.value),
                              textDirection: TextDirection.ltr,
                              style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const Spacer(),
                            Text(nameById[entry.key] ?? entry.key, style: AppTextStyles.caption),
                          ],
                        ),
                      ),
                  ],
                ],
              ),
            ),
          );
        },
        loading: () => const SkeletonBox(height: 110, borderRadius: 16),
        error: (_, _) => const SizedBox.shrink(),
      ),
    );
  }
}

class _ExpenseListView extends ConsumerStatefulWidget {
  const _ExpenseListView();

  @override
  ConsumerState<_ExpenseListView> createState() => _ExpenseListViewState();
}

class _ExpenseListViewState extends ConsumerState<_ExpenseListView> {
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
      ref.read(expenseListProvider.notifier).loadMore();
    }
  }

  Future<void> _confirmDelete(Expense expense) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppStrings.deleteExpenseConfirmTitle),
        content: Text(AppStrings.deleteExpenseConfirmBody),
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
      await ref.read(expenseRepositoryProvider).softDelete(expense.id);
      ref.read(expenseListProvider.notifier).refresh();
      ref.invalidate(expenseRangeAmountsProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.expenseDeleted), backgroundColor: AppColors.primaryDarkGreen),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.genericError), backgroundColor: AppColors.expenseRed),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(expenseListProvider);
    final categories = ref.watch(allExpenseCategoriesProvider).valueOrNull ?? const <ExpenseCategory>[];
    final categoryById = {for (final c in categories) c.id: c};

    return RefreshIndicator(
      color: AppColors.primaryGreen,
      onRefresh: () => ref.read(expenseListProvider.notifier).refresh(),
      child: _buildBody(state, categoryById),
    );
  }

  Widget _buildBody(ExpenseListState state, Map<String, ExpenseCategory> categoryById) {
    if (state.isLoading && state.items.isEmpty) {
      return ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: 6,
        separatorBuilder: (context, index) => const SizedBox(height: 10),
        itemBuilder: (context, index) => const SkeletonBox(height: 74, borderRadius: 16),
      );
    }
    if (state.error != null && state.items.isEmpty) {
      return ErrorStateView(onRetry: () => ref.read(expenseListProvider.notifier).refresh());
    }
    if (state.items.isEmpty) {
      return ListView(
        controller: _scrollController,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 60),
            child: EmptyStateView(message: AppStrings.noExpensesFound, icon: Icons.receipt_long_outlined),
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
        final expense = state.items[index];
        final category = categoryById[expense.categoryId];
        return _ExpenseRow(
          expense: expense,
          category: category,
          onTap: () => showAddExpenseSheet(context, existing: expense),
          onDelete: () => _confirmDelete(expense),
        );
      },
    );
  }
}

class _ExpenseRow extends ConsumerWidget {
  const _ExpenseRow({
    required this.expense,
    required this.category,
    required this.onTap,
    required this.onDelete,
  });

  final Expense expense;
  final ExpenseCategory? category;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final animalAsync = expense.animalId != null ? ref.watch(animalByIdProvider(expense.animalId!)) : null;

    return Card(
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: AppColors.lightGreenBg,
          child: Icon(
            ExpenseCategoryDisplay.iconFor(category?.nameKey ?? 'other'),
            color: AppColors.primaryGreen,
            size: 20,
          ),
        ),
        title: Text(expense.title, style: AppTextStyles.body, textAlign: TextAlign.right),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${category?.nameUrdu ?? ''} • ${DateFormat('d MMMM yyyy', 'ur').format(expense.expenseDate)}',
              style: AppTextStyles.caption,
              textAlign: TextAlign.right,
            ),
            if (animalAsync?.valueOrNull != null)
              Text(animalAsync!.valueOrNull!.displayName, style: AppTextStyles.caption, textAlign: TextAlign.right),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              AppNumberFormat.precise(expense.amount),
              textDirection: TextDirection.ltr,
              style: AppTextStyles.title.copyWith(color: AppColors.expenseRed, fontWeight: FontWeight.w800),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: AppColors.expenseRed, size: 20),
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }
}
