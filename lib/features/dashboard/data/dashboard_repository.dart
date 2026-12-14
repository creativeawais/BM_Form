import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/dashboard_summary.dart';

class DashboardRepository {
  DashboardRepository(this._client);

  final SupabaseClient _client;

  Future<DashboardSummary> fetchSummary({
    required DateTime start,
    required DateTime end,
  }) async {
    final data = await _client.rpc(
      'get_dashboard_summary',
      params: {
        'p_start_date': _formatDate(start),
        'p_end_date': _formatDate(end),
      },
    );
    return DashboardSummary.fromMap(data as Map<String, dynamic>);
  }

  String _formatDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
