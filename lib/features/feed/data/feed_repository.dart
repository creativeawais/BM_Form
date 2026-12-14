import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/animal_feed_cost_breakdown.dart';
import '../domain/feed_entry.dart';
import '../domain/feed_rate.dart';

class FeedRepository {
  FeedRepository(this._client);

  final SupabaseClient _client;

  static const pageSize = 20;
  // Natural uniqueness is (farm_id, animal_id, feed_date, item_key), not the
  // id primary key -- upserting on that target turns "enter this animal's
  // feed again for the same day/item" into an edit instead of a duplicate.
  static const _conflictTarget = 'farm_id,animal_id,feed_date,item_key';

  Future<List<FeedRate>> fetchActiveRates(String farmId) async {
    final data = await _client
        .from('feed_rates')
        .select()
        .eq('farm_id', farmId)
        .eq('is_active', true);
    return (data as List)
        .map((row) => FeedRate.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  /// Insert-new-row-and-deactivate-old, done atomically server-side so there
  /// is never a window with zero active rows for an item. See
  /// update_feed_rate() in supabase/migrations.
  Future<FeedRate> updateRate({
    required String itemKey,
    required double rate,
    required double defaultQty,
  }) async {
    final data = await _client.rpc(
      'update_feed_rate',
      params: {'p_item_key': itemKey, 'p_rate': rate, 'p_qty': defaultQty},
    );
    return FeedRate.fromMap(data as Map<String, dynamic>);
  }

  Future<List<FeedEntry>> fetchForDate({
    required String farmId,
    required DateTime date,
  }) async {
    final data = await _client
        .from('animal_daily_feed')
        .select()
        .eq('farm_id', farmId)
        .eq('feed_date', FeedEntry.dateOnly(date));
    return (data as List)
        .map((row) => FeedEntry.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  Future<List<FeedEntry>> fetchForAnimal({
    required String animalId,
    required int page,
  }) async {
    final data = await _client
        .from('animal_daily_feed')
        .select()
        .eq('animal_id', animalId)
        .order('feed_date', ascending: false)
        .range(page * pageSize, page * pageSize + pageSize - 1);
    return (data as List)
        .map((row) => FeedEntry.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  /// Every row saved in a single round trip.
  Future<void> upsertMany(List<Map<String, dynamic>> writeMaps) async {
    if (writeMaps.isEmpty) return;
    await _client.from('animal_daily_feed').upsert(writeMaps, onConflict: _conflictTarget);
  }

  Future<void> deleteEntry(String id) async {
    await _client.from('animal_daily_feed').delete().eq('id', id);
  }

  Future<List<AnimalFeedCostBreakdown>> fetchAnimalCostBreakdown(String animalId) async {
    final data = await _client.rpc('animal_feed_cost_breakdown', params: {'p_animal_id': animalId});
    return (data as List)
        .map((row) => AnimalFeedCostBreakdown.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  /// Farm-wide feed cost for a bounded date range -- summed client-side since
  /// a date range's row count is small (farm_id+feed_date is already indexed).
  Future<double> fetchFarmCostTotal({
    required String farmId,
    required DateTime start,
    required DateTime end,
  }) async {
    final data = await _client
        .from('animal_daily_feed')
        .select('total_cost')
        .eq('farm_id', farmId)
        .gte('feed_date', FeedEntry.dateOnly(start))
        .lte('feed_date', FeedEntry.dateOnly(end));
    return (data as List).fold<double>(
      0.0,
      (sum, row) => sum + ((row as Map<String, dynamic>)['total_cost'] as num).toDouble(),
    );
  }
}
