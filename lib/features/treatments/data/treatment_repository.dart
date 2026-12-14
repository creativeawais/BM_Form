import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/treatment.dart';
import '../domain/treatment_filters.dart';

class TreatmentRepository {
  TreatmentRepository(this._client);

  final SupabaseClient _client;

  static const pageSize = 20;
  static const _prescriptionsBucket = 'prescriptions';
  static const _embed = '*, treatment_medicines(*)';

  Future<List<Treatment>> fetchTreatments({
    required String farmId,
    required DateTime dateFrom,
    required DateTime dateTo,
    TreatmentFilters filters = const TreatmentFilters(),
    required int page,
  }) async {
    var query = _client
        .from('animal_treatments')
        .select(_embed)
        .eq('farm_id', farmId)
        .gte('treatment_date', Treatment.dateOnly(dateFrom))
        .lte('treatment_date', Treatment.dateOnly(dateTo));
    if (filters.animalId != null) query = query.eq('animal_id', filters.animalId!);
    if (filters.recoveryStatus != null) query = query.eq('recovery_status', filters.recoveryStatus!);
    if (filters.doctorName != null) query = query.eq('doctor_name', filters.doctorName!);

    final data = await query
        .order('treatment_date', ascending: false)
        .range(page * pageSize, page * pageSize + pageSize - 1);
    return (data as List).map((row) => Treatment.fromMap(row as Map<String, dynamic>)).toList();
  }

  /// Unpaginated, minimal-ish (still embeds treatment_medicines for cost) --
  /// backs the filter-aware summary card, same bounded-range assumption as
  /// expenses/sales.
  Future<List<Treatment>> fetchAmountsForRange({
    required String farmId,
    required DateTime dateFrom,
    required DateTime dateTo,
    TreatmentFilters filters = const TreatmentFilters(),
  }) async {
    var query = _client
        .from('animal_treatments')
        .select(_embed)
        .eq('farm_id', farmId)
        .gte('treatment_date', Treatment.dateOnly(dateFrom))
        .lte('treatment_date', Treatment.dateOnly(dateTo));
    if (filters.animalId != null) query = query.eq('animal_id', filters.animalId!);
    if (filters.recoveryStatus != null) query = query.eq('recovery_status', filters.recoveryStatus!);
    if (filters.doctorName != null) query = query.eq('doctor_name', filters.doctorName!);

    final data = await query;
    return (data as List).map((row) => Treatment.fromMap(row as Map<String, dynamic>)).toList();
  }

  Future<Treatment> getById(String id) async {
    final data = await _client.from('animal_treatments').select(_embed).eq('id', id).single();
    return Treatment.fromMap(data);
  }

  Future<List<Treatment>> fetchForAnimal(String animalId, {int page = 0}) async {
    final data = await _client
        .from('animal_treatments')
        .select(_embed)
        .eq('animal_id', animalId)
        .order('treatment_date', ascending: false)
        .range(page * pageSize, page * pageSize + pageSize - 1);
    return (data as List).map((row) => Treatment.fromMap(row as Map<String, dynamic>)).toList();
  }

  Map<String, dynamic> _medicineRowJson(({String medicineId, double quantityUsed, double cost}) row) {
    return {'medicine_id': row.medicineId, 'quantity_used': row.quantityUsed, 'cost': row.cost};
  }

  /// Inserts the treatment row, then hands the medicine rows to
  /// save_treatment_medicines() so stock is deducted atomically in one
  /// transaction (see migration 20260719185354).
  Future<String> createWithMedicines({
    required Map<String, dynamic> treatmentWriteMap,
    required String farmId,
    required List<({String medicineId, double quantityUsed, double cost})> medicineRows,
  }) async {
    final created = await _client
        .from('animal_treatments')
        .insert({...treatmentWriteMap, 'farm_id': farmId})
        .select()
        .single();
    final treatmentId = created['id'] as String;

    if (medicineRows.isNotEmpty) {
      await _client.rpc('save_treatment_medicines', params: {
        'p_treatment_id': treatmentId,
        'p_rows': medicineRows.map(_medicineRowJson).toList(),
      });
    }

    return treatmentId;
  }

  /// Updates the treatment row, then replaces its medicine rows atomically
  /// via save_treatment_medicines() -- correct regardless of which rows
  /// were added, removed, or had their quantity changed, since the DB
  /// function never tries to diff old vs new, it just restores-then-reapplies.
  Future<void> updateWithMedicines({
    required String treatmentId,
    required Map<String, dynamic> treatmentWriteMap,
    required String farmId,
    required List<({String medicineId, double quantityUsed, double cost})> medicineRows,
  }) async {
    await _client.from('animal_treatments').update(treatmentWriteMap).eq('id', treatmentId);
    await _client.rpc('save_treatment_medicines', params: {
      'p_treatment_id': treatmentId,
      'p_rows': medicineRows.map(_medicineRowJson).toList(),
    });
  }

  /// Restores stock for every linked medicine row (empty rows list) before
  /// deleting the treatment itself.
  Future<void> deleteTreatment(String treatmentId) async {
    await _client.rpc('save_treatment_medicines', params: {
      'p_treatment_id': treatmentId,
      'p_rows': <Map<String, dynamic>>[],
    });
    await _client.from('animal_treatments').delete().eq('id', treatmentId);
  }

  Future<String> uploadPrescription({
    required String farmId,
    required String treatmentId,
    required File file,
  }) async {
    final path = '$farmId/$treatmentId.jpg';
    await _client.storage.from(_prescriptionsBucket).upload(
          path,
          file,
          fileOptions: const FileOptions(upsert: true),
        );
    return path;
  }

  Future<void> setAttachmentUrl(String treatmentId, String? path) async {
    await _client.from('animal_treatments').update({'attachment_url': path}).eq('id', treatmentId);
  }
}
