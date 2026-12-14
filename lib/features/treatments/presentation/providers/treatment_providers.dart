import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/supabase_provider.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../dashboard/domain/date_range.dart';
import '../../data/treatment_repository.dart';
import '../../domain/treatment.dart';
import '../../domain/treatment_filters.dart';
import 'treatment_list_notifier.dart';
import 'treatment_list_state.dart';

final treatmentRepositoryProvider = Provider<TreatmentRepository>((ref) {
  return TreatmentRepository(ref.watch(supabaseClientProvider));
});

final treatmentsDateRangeProvider = StateProvider.autoDispose<DashboardDateRange>((ref) {
  return DashboardDateRange.forPreset(DateRangePreset.thisMonth);
});

final treatmentFiltersProvider = StateProvider.autoDispose<TreatmentFilters>((ref) {
  return const TreatmentFilters();
});

final treatmentListProvider =
    StateNotifierProvider.autoDispose<TreatmentListNotifier, TreatmentListState>((ref) {
  final farmId = ref.watch(currentProfileProvider).valueOrNull?.farmId ?? '';
  final dateRange = ref.watch(treatmentsDateRangeProvider);
  final filters = ref.watch(treatmentFiltersProvider);
  return TreatmentListNotifier(ref.watch(treatmentRepositoryProvider), farmId, dateRange, filters);
});

// Filter-aware, backs the summary card -- same rule as expenses/sales.
final treatmentRangeAmountsProvider = FutureProvider.autoDispose<List<Treatment>>((ref) async {
  final farmId = ref.watch(currentProfileProvider).valueOrNull?.farmId;
  if (farmId == null) return const [];
  final range = ref.watch(treatmentsDateRangeProvider);
  final filters = ref.watch(treatmentFiltersProvider);
  return ref.watch(treatmentRepositoryProvider).fetchAmountsForRange(
        farmId: farmId,
        dateFrom: range.start,
        dateTo: range.end,
        filters: filters,
      );
});

final treatmentByIdProvider = FutureProvider.autoDispose.family<Treatment, String>((ref, id) {
  return ref.watch(treatmentRepositoryProvider).getById(id);
});

final animalTreatmentsProvider =
    FutureProvider.autoDispose.family<List<Treatment>, String>((ref, animalId) {
  return ref.watch(treatmentRepositoryProvider).fetchForAnimal(animalId);
});
