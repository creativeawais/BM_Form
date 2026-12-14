import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/animal.dart';
import '../domain/animal_exceptions.dart';
import '../domain/animal_filters.dart';
import '../domain/animal_profitability.dart';

class AnimalRepository {
  AnimalRepository(this._client);

  final SupabaseClient _client;

  static const pageSize = 20;
  static const _bucket = 'animal-images';

  Future<List<Animal>> fetchPage({
    required int page,
    required AnimalFilters filters,
  }) async {
    final search = filters.search.trim();
    final data = await _client.rpc(
      'list_animals',
      params: {
        'p_search': search.isEmpty ? null : search,
        'p_status': filters.status,
        'p_breed': filters.breed,
        'p_health_status': filters.healthStatuses,
        'p_is_milking': filters.isMilking,
        'p_is_pregnant': filters.isPregnant,
        'p_sort': filters.sort.value,
        'p_limit': pageSize,
        'p_offset': page * pageSize,
      },
    );
    return (data as List)
        .map((row) => Animal.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  Future<Animal> getById(String id) async {
    final data = await _client.from('animals').select().eq('id', id).single();
    // getById reads the raw table (no avg_daily_milk column there -- it's
    // computed only inside list_animals), so the same 7-day average is
    // replicated here for the profile screen's summary strip.
    final sevenDaysAgo = DateTime.now().subtract(const Duration(days: 6));
    final cutoff = '${sevenDaysAgo.year.toString().padLeft(4, '0')}-'
        '${sevenDaysAgo.month.toString().padLeft(2, '0')}-'
        '${sevenDaysAgo.day.toString().padLeft(2, '0')}';
    final milkRows = await _client
        .from('milk_entries')
        .select('total_qty')
        .eq('animal_id', id)
        .gte('entry_date', cutoff);
    final qtys = (milkRows as List).map((r) => ((r as Map)['total_qty'] as num).toDouble());
    final avgDailyMilk = qtys.isEmpty ? 0.0 : qtys.reduce((a, b) => a + b) / qtys.length;
    return Animal.fromMap({...data, 'avg_daily_milk': avgDailyMilk});
  }

  /// Unpaginated on purpose: the bulk milk-entry screen needs every
  /// currently-milking animal visible at once (it's a data-entry form, not
  /// a browsable list) -- a farm's milking herd is a small bounded subset
  /// of the whole animals table, not "the whole table".
  Future<List<Animal>> fetchAllMilkingAnimals(String farmId) async {
    final data = await _client
        .from('animals')
        .select()
        .eq('farm_id', farmId)
        .eq('is_milking', true)
        .isFilter('deleted_at', null)
        .order('tag_number');
    return (data as List)
        .map((row) => Animal.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  /// Unpaginated on purpose, same reasoning as fetchAllMilkingAnimals: the
  /// feed entry screen needs every animal that can still be fed visible at
  /// once. "Active" here means the feed module's own definition -- not
  /// deleted, not sold -- not the is_active column, which this table
  /// doesn't actually keep in sync with status changes.
  Future<List<Animal>> fetchAllActiveAnimals(String farmId) async {
    final data = await _client
        .from('animals')
        .select()
        .eq('farm_id', farmId)
        .neq('status', 'sold')
        .isFilter('deleted_at', null)
        .order('tag_number');
    return (data as List)
        .map((row) => Animal.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  Future<AnimalProfitability> fetchProfitability(String animalId) async {
    final data = await _client.rpc('animal_profitability', params: {'p_animal_id': animalId});
    final row = (data as List).first as Map<String, dynamic>;
    return AnimalProfitability.fromMap(row);
  }

  Future<List<String>> fetchDistinctBreeds() async {
    final data = await _client
        .from('animals')
        .select('breed')
        .not('breed', 'is', null)
        .isFilter('deleted_at', null);

    final breeds = <String>{};
    for (final row in data as List) {
      final breed = (row as Map<String, dynamic>)['breed'] as String?;
      if (breed != null && breed.trim().isNotEmpty) breeds.add(breed.trim());
    }
    final list = breeds.toList()..sort();
    return list;
  }

  Future<bool> isTagNumberTaken(
    String farmId,
    String tagNumber, {
    String? excludeId,
  }) async {
    final data = await _client
        .from('animals')
        .select('id')
        .eq('farm_id', farmId)
        .eq('tag_number', tagNumber)
        .isFilter('deleted_at', null);

    final rows = data as List;
    if (excludeId == null) return rows.isNotEmpty;
    return rows.any((row) => (row as Map<String, dynamic>)['id'] != excludeId);
  }

  /// Create with no image yet, so we have a real id to upload against.
  Future<Animal> create(Map<String, dynamic> writeMap, String farmId) async {
    try {
      final data = await _client
          .from('animals')
          .insert({...writeMap, 'farm_id': farmId})
          .select()
          .single();
      return Animal.fromMap(data);
    } on PostgrestException catch (e) {
      if (e.code == '23505') throw const DuplicateTagNumberException();
      rethrow;
    }
  }

  Future<Animal> update(String id, Map<String, dynamic> writeMap) async {
    try {
      final data = await _client
          .from('animals')
          .update(writeMap)
          .eq('id', id)
          .select()
          .single();
      return Animal.fromMap(data);
    } on PostgrestException catch (e) {
      if (e.code == '23505') throw const DuplicateTagNumberException();
      rethrow;
    }
  }

  Future<void> setImagePath(String id, String? imagePath) async {
    await _client.from('animals').update({'image_path': imagePath}).eq('id', id);
  }

  Future<void> updateNotes(String id, String? notes) async {
    await _client.from('animals').update({'notes': notes}).eq('id', id);
  }

  Future<void> softDelete(String id) async {
    await _client
        .from('animals')
        .update({'deleted_at': DateTime.now().toUtc().toIso8601String()})
        .eq('id', id);
  }

  /// Always the SAME path for a given animal ("{farm_id}/{animal_id}.jpg"),
  /// so re-uploading with upsert:true replaces the old file in place instead
  /// of orphaning it. The bucket is public, so AnimalImageService reads this
  /// path back into a URL at display time rather than one being minted here.
  Future<String> uploadImage({
    required String farmId,
    required String animalId,
    required File file,
  }) async {
    final path = '$farmId/$animalId.jpg';

    await _client.storage.from(_bucket).upload(
          path,
          file,
          fileOptions: const FileOptions(upsert: true),
        );

    return path;
  }

  Future<void> deleteImage(String path) async {
    await _client.storage.from(_bucket).remove([path]);
  }
}
