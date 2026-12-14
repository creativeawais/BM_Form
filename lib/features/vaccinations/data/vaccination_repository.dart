import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/vaccination.dart';

class VaccinationRepository {
  VaccinationRepository(this._client);

  final SupabaseClient _client;

  static const pageSize = 20;

  /// Unpaginated -- upcoming vaccinations (next_vaccination_date in the
  /// future) is a small, bounded set for a farm.
  Future<List<Vaccination>> fetchUpcoming(String farmId) async {
    final today = Vaccination.dateOnly(DateTime.now());
    final data = await _client
        .from('vaccinations')
        .select()
        .eq('farm_id', farmId)
        .not('next_vaccination_date', 'is', null)
        .gte('next_vaccination_date', today)
        .order('next_vaccination_date');
    return (data as List).map((row) => Vaccination.fromMap(row as Map<String, dynamic>)).toList();
  }

  Future<List<Vaccination>> fetchHistory({required String farmId, required int page}) async {
    final data = await _client
        .from('vaccinations')
        .select()
        .eq('farm_id', farmId)
        .order('vaccination_date', ascending: false)
        .range(page * pageSize, page * pageSize + pageSize - 1);
    return (data as List).map((row) => Vaccination.fromMap(row as Map<String, dynamic>)).toList();
  }

  Future<List<Vaccination>> fetchForAnimal(String animalId) async {
    final data = await _client
        .from('vaccinations')
        .select()
        .eq('animal_id', animalId)
        .order('vaccination_date', ascending: false);
    return (data as List).map((row) => Vaccination.fromMap(row as Map<String, dynamic>)).toList();
  }

  Future<Vaccination> getById(String id) async {
    final data = await _client.from('vaccinations').select().eq('id', id).single();
    return Vaccination.fromMap(data);
  }

  Future<void> create(Map<String, dynamic> writeMap, String farmId) async {
    await _client.from('vaccinations').insert({...writeMap, 'farm_id': farmId});
  }

  Future<void> update(String id, Map<String, dynamic> writeMap) async {
    await _client.from('vaccinations').update(writeMap).eq('id', id);
  }

  Future<void> delete(String id) async {
    await _client.from('vaccinations').delete().eq('id', id);
  }
}
