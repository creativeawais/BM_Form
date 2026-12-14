import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/supabase_provider.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../dashboard/domain/date_range.dart';
import '../../data/sales_repository.dart';
import '../../domain/milk_sale_filters.dart';
import 'sales_list_notifier.dart';
import 'sales_list_state.dart';

final salesRepositoryProvider = Provider<SalesRepository>((ref) {
  return SalesRepository(ref.watch(supabaseClientProvider));
});

final salesDateRangeProvider = StateProvider.autoDispose<DashboardDateRange>((ref) {
  return DashboardDateRange.forPreset(DateRangePreset.today);
});

final salesFiltersProvider = StateProvider.autoDispose<MilkSaleFilters>((ref) {
  return const MilkSaleFilters();
});

final salesListProvider = StateNotifierProvider.autoDispose<SalesListNotifier, SalesListState>((ref) {
  final farmId = ref.watch(currentProfileProvider).valueOrNull?.farmId ?? '';
  final dateRange = ref.watch(salesDateRangeProvider);
  final filters = ref.watch(salesFiltersProvider);
  return SalesListNotifier(ref.watch(salesRepositoryProvider), farmId, dateRange, filters);
});

// Backs the summary card -- respects the active filters (same rule as
// expenses), so the card never disagrees with the filtered list below it.
final salesRangeAmountsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final farmId = ref.watch(currentProfileProvider).valueOrNull?.farmId;
  if (farmId == null) return const [];
  final range = ref.watch(salesDateRangeProvider);
  final filters = ref.watch(salesFiltersProvider);
  return ref.watch(salesRepositoryProvider).fetchAmountsForRange(
        farmId: farmId,
        dateFrom: range.start,
        dateTo: range.end,
        filters: filters,
      );
});
