import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/supabase_provider.dart';
import '../../data/audit_log_repository.dart';
import '../../domain/audit_log_filters.dart';
import 'audit_log_list_notifier.dart';
import 'audit_log_list_state.dart';

final auditLogRepositoryProvider = Provider<AuditLogRepository>((ref) {
  return AuditLogRepository(ref.watch(supabaseClientProvider));
});

final auditLogFiltersProvider = StateProvider.autoDispose<AuditLogFilters>((ref) {
  return const AuditLogFilters();
});

final auditLogListProvider =
    StateNotifierProvider.autoDispose<AuditLogListNotifier, AuditLogListState>((ref) {
  final filters = ref.watch(auditLogFiltersProvider);
  return AuditLogListNotifier(ref.watch(auditLogRepositoryProvider), filters);
});
