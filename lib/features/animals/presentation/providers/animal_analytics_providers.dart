import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../dashboard/domain/date_range.dart';
import '../../../reports/presentation/providers/reports_providers.dart';

final animalAnalyticsDateRangeProvider = StateProvider.autoDispose<DashboardDateRange>((ref) {
  return DashboardDateRange.forPreset(DateRangePreset.thisMonth);
});

final animalAnalyticsMilkRankingProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  final range = ref.watch(animalAnalyticsDateRangeProvider);
  return ref.watch(reportsRepositoryProvider).fetchAnimalMilkRanking(range.start, range.end);
});

final animalAnalyticsProfitabilityProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  return ref.watch(reportsRepositoryProvider).fetchAnimalProfitabilityAll();
});
