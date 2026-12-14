import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/audit_log_entry.dart';
import '../domain/audit_log_filters.dart';

class AuditLogRepository {
  AuditLogRepository(this._client);

  final SupabaseClient _client;

  static const pageSize = 20;

  static String _d(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<List<AuditLogEntry>> fetchPage({
    required int page,
    required AuditLogFilters filters,
  }) async {
    var query = _client.from('audit_logs').select();

    if (filters.tableName != null) {
      query = query.eq('table_name', filters.tableName!);
    }
    if (filters.from != null) {
      query = query.gte('created_at', '${_d(filters.from!)}T00:00:00');
    }
    if (filters.to != null) {
      query = query.lte('created_at', '${_d(filters.to!)}T23:59:59');
    }

    final data = await query
        .order('created_at', ascending: false)
        .range(page * pageSize, page * pageSize + pageSize - 1);

    final entries = (data as List)
        .map((row) => AuditLogEntry.fromMap(row as Map<String, dynamic>))
        .toList();

    // audit_logs.performed_by references auth.users, not public.profiles --
    // PostgREST can't embed across that indirection, so names are resolved
    // with a second, batched lookup instead.
    final performerIds = entries.map((e) => e.performedBy).whereType<String>().toSet().toList();
    if (performerIds.isEmpty) return entries;

    final profiles = await _client.from('profiles').select('id, full_name').inFilter('id', performerIds);
    final namesById = {for (final p in profiles as List) p['id'] as String: p['full_name'] as String?};

    return [for (final e in entries) e.copyWithPerformerName(namesById[e.performedBy])];
  }
}
