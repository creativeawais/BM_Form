import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/supabase_provider.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../dashboard/domain/date_range.dart';
import '../../data/expense_repository.dart';
import '../../domain/expense.dart';
import '../../domain/expense_category.dart';
import '../../domain/expense_filters.dart';
import 'expense_list_notifier.dart';
import 'expense_list_state.dart';

final expenseRepositoryProvider = Provider<ExpenseRepository>((ref) {
  return ExpenseRepository(ref.watch(supabaseClientProvider));
});

final expensesDateRangeProvider = StateProvider.autoDispose<DashboardDateRange>((ref) {
  return DashboardDateRange.forPreset(DateRangePreset.thisMonth);
});

final expenseFiltersProvider = StateProvider.autoDispose<ExpenseFilters>((ref) {
  return const ExpenseFilters();
});

final expenseListProvider =
    StateNotifierProvider.autoDispose<ExpenseListNotifier, ExpenseListState>((ref) {
  final farmId = ref.watch(currentProfileProvider).valueOrNull?.farmId ?? '';
  final dateRange = ref.watch(expensesDateRangeProvider);
  final filters = ref.watch(expenseFiltersProvider);
  return ExpenseListNotifier(ref.watch(expenseRepositoryProvider), farmId, dateRange, filters);
});

// Backs the summary card: total + compact per-category breakdown for the
// same date range AND filters as the list, so the card never shows a
// different number than what the filtered list below it actually contains.
final expenseRangeAmountsProvider =
    FutureProvider.autoDispose<List<(String, double)>>((ref) async {
  final farmId = ref.watch(currentProfileProvider).valueOrNull?.farmId;
  if (farmId == null) return const [];
  final range = ref.watch(expensesDateRangeProvider);
  final filters = ref.watch(expenseFiltersProvider);
  return ref.watch(expenseRepositoryProvider).fetchAmountsForRange(
        farmId: farmId,
        dateFrom: range.start,
        dateTo: range.end,
        filters: filters,
      );
});

final expenseCategoriesProvider = FutureProvider.autoDispose<List<ExpenseCategory>>((ref) async {
  final farmId = ref.watch(currentProfileProvider).valueOrNull?.farmId;
  if (farmId == null) return const [];
  return ref.watch(expenseRepositoryProvider).fetchCategories(farmId: farmId);
});

final animalExpensesProvider =
    FutureProvider.autoDispose.family<List<Expense>, String>((ref, animalId) {
  return ref.watch(expenseRepositoryProvider).fetchForAnimal(animalId);
});

final allExpenseCategoriesProvider =
    FutureProvider.autoDispose<List<ExpenseCategory>>((ref) async {
  final farmId = ref.watch(currentProfileProvider).valueOrNull?.farmId;
  if (farmId == null) return const [];
  return ref.watch(expenseRepositoryProvider).fetchCategories(farmId: farmId, includeInactive: true);
});
