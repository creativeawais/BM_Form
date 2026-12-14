import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/supabase_provider.dart';
import '../../data/dashboard_repository.dart';
import '../../domain/dashboard_summary.dart';
import '../../domain/date_range.dart';

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return DashboardRepository(ref.watch(supabaseClientProvider));
});

final dashboardDateRangeProvider = StateProvider<DashboardDateRange>((ref) {
  return DashboardDateRange.forPreset(DateRangePreset.today);
});

final dashboardSummaryProvider = FutureProvider.autoDispose<DashboardSummary>((ref) {
  final range = ref.watch(dashboardDateRangeProvider);
  return ref.watch(dashboardRepositoryProvider).fetchSummary(
        start: range.start,
        end: range.end,
      );
});
