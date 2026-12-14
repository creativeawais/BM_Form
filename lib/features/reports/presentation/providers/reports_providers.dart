import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/supabase_provider.dart';
import '../../../dashboard/domain/date_range.dart';
import '../../data/reports_repository.dart';

final reportsRepositoryProvider = Provider<ReportsRepository>((ref) {
  return ReportsRepository(ref.watch(supabaseClientProvider));
});

final reportsDateRangeProvider = StateProvider.autoDispose<DashboardDateRange>((ref) {
  return DashboardDateRange.forPreset(DateRangePreset.thisMonth);
});

final milkProductionReportProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) {
  final range = ref.watch(reportsDateRangeProvider);
  return ref.watch(reportsRepositoryProvider).fetchMilkProduction(range.start, range.end);
});

final milkSalesReportProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) {
  final range = ref.watch(reportsDateRangeProvider);
  return ref.watch(reportsRepositoryProvider).fetchMilkSales(range.start, range.end);
});

final expensesReportProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) {
  final range = ref.watch(reportsDateRangeProvider);
  return ref.watch(reportsRepositoryProvider).fetchExpenses(range.start, range.end);
});

final profitLossReportProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) {
  final range = ref.watch(reportsDateRangeProvider);
  return ref.watch(reportsRepositoryProvider).fetchProfitLoss(range.start, range.end);
});

final animalMilkRankingProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  final range = ref.watch(reportsDateRangeProvider);
  return ref.watch(reportsRepositoryProvider).fetchAnimalMilkRanking(range.start, range.end);
});

final animalProfitabilityAllProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  return ref.watch(reportsRepositoryProvider).fetchAnimalProfitabilityAll();
});
