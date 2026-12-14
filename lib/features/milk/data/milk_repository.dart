import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/milk_animal_stats.dart';
import '../domain/milk_collective_entry.dart';
import '../domain/milk_entry.dart';

class MilkRepository {
  MilkRepository(this._client);

  final SupabaseClient _client;

  static const pageSize = 20;
  // The natural uniqueness here is (farm_id, animal_id, entry_date), not the
  // id primary key -- upserting on that target is what turns "enter the
  // same day again" into an edit instead of a duplicate-key error.
  static const _conflictTarget = 'farm_id,animal_id,entry_date';

  Future<List<MilkEntry>> fetchForDate({
    required String farmId,
    required DateTime date,
  }) async {
    final data = await _client
        .from('milk_entries')
        .select()
        .eq('farm_id', farmId)
        .eq('entry_date', MilkEntry.dateOnly(date));
    return (data as List)
        .map((row) => MilkEntry.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  Future<List<MilkEntry>> fetchForAnimal({
    required String animalId,
    required int page,
  }) async {
    final data = await _client
        .from('milk_entries')
        .select()
        .eq('animal_id', animalId)
        .order('entry_date', ascending: false)
        .range(page * pageSize, page * pageSize + pageSize - 1);
    return (data as List)
        .map((row) => MilkEntry.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  Future<void> upsertOne(Map<String, dynamic> writeMap) async {
    await _client.from('milk_entries').upsert(writeMap, onConflict: _conflictTarget);
  }

  /// Every row saved in a single round trip.
  Future<void> upsertMany(List<Map<String, dynamic>> writeMaps) async {
    if (writeMaps.isEmpty) return;
    await _client.from('milk_entries').upsert(writeMaps, onConflict: _conflictTarget);
  }

  Future<void> deleteEntry(String id) async {
    await _client.from('milk_entries').delete().eq('id', id);
  }

  /// The whole-herd combined entry for a day, if the farmer used the
  /// collective shortcut instead of (or alongside) per-animal rows.
  Future<MilkCollectiveEntry?> fetchCollectiveForDate({
    required String farmId,
    required DateTime date,
  }) async {
    final data = await _client
        .from('milk_collective_entries')
        .select()
        .eq('farm_id', farmId)
        .eq('entry_date', MilkEntry.dateOnly(date))
        .maybeSingle();
    return data == null ? null : MilkCollectiveEntry.fromMap(data);
  }

  Future<void> upsertCollective(Map<String, dynamic> writeMap) async {
    await _client
        .from('milk_collective_entries')
        .upsert(writeMap, onConflict: 'farm_id,entry_date');
  }

  /// One row per day for the last 30 days -- for the animal profile's
  /// دودھ tab chart. Bounded to at most 30 rows, so no SQL aggregation is
  /// needed; the chart plots each day's total directly.
  Future<List<MilkEntry>> fetchLast30Days(String animalId) async {
    final cutoff = MilkEntry.dateOnly(DateTime.now().subtract(const Duration(days: 29)));
    final data = await _client
        .from('milk_entries')
        .select()
        .eq('animal_id', animalId)
        .gte('entry_date', cutoff)
        .order('entry_date');
    return (data as List)
        .map((row) => MilkEntry.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  /// Full-history total/average, independent of pagination.
  Future<MilkAnimalStats> fetchAnimalStats(String animalId) async {
    final data = await _client.rpc('get_animal_milk_stats', params: {'p_animal_id': animalId});
    final row = (data as List).first as Map<String, dynamic>;
    return MilkAnimalStats.fromMap(row);
  }
}
