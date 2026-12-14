import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/medicine.dart';

class MedicineRepository {
  MedicineRepository(this._client);

  final SupabaseClient _client;

  Future<List<Medicine>> fetchMedicines(String farmId) async {
    final data = await _client.from('medicines').select().eq('farm_id', farmId).order('name');
    return (data as List).map((row) => Medicine.fromMap(row as Map<String, dynamic>)).toList();
  }

  Future<Medicine> getById(String id) async {
    final data = await _client.from('medicines').select().eq('id', id).single();
    return Medicine.fromMap(data);
  }

  Future<Medicine> create(Map<String, dynamic> writeMap, String farmId) async {
    final data = await _client
        .from('medicines')
        .insert({...writeMap, 'farm_id': farmId})
        .select()
        .single();
    return Medicine.fromMap(data);
  }

  Future<Medicine> update(String id, Map<String, dynamic> writeMap) async {
    final data = await _client.from('medicines').update(writeMap).eq('id', id).select().single();
    return Medicine.fromMap(data);
  }

  Future<void> delete(String id) async {
    await _client.from('medicines').delete().eq('id', id);
  }

  /// Positive delta adds stock back (edit/delete reversal), negative
  /// consumes it (new usage) -- treatment save/edit/delete all route through
  /// this so the increment is never computed ad-hoc in more than one place.
  Future<void> adjustStock(String medicineId, double delta) async {
    final current = await _client.from('medicines').select('current_stock').eq('id', medicineId).single();
    final newStock = (current['current_stock'] as num).toDouble() + delta;
    await _client.from('medicines').update({'current_stock': newStock}).eq('id', medicineId);
  }
}
