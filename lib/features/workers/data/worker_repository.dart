import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/worker.dart';
import '../domain/worker_balance.dart';
import '../domain/worker_payment.dart';

class WorkerRepository {
  WorkerRepository(this._client);

  final SupabaseClient _client;

  static const paymentPageSize = 20;

  Future<List<Worker>> fetchWorkers(String farmId) async {
    final data = await _client.from('workers').select().eq('farm_id', farmId).order('name');
    return (data as List).map((row) => Worker.fromMap(row as Map<String, dynamic>)).toList();
  }

  Future<Worker> getById(String id) async {
    final data = await _client.from('workers').select().eq('id', id).single();
    return Worker.fromMap(data);
  }

  /// Farm-wide, unpaginated -- one row per worker for the given month
  /// (defaults to current month server-side if null isn't passed).
  Future<List<WorkerBalance>> fetchBalances(DateTime month) async {
    final data = await _client.rpc('worker_balances', params: {'p_month': Worker.dateOnly(month)});
    return (data as List).map((row) => WorkerBalance.fromMap(row as Map<String, dynamic>)).toList();
  }

  Future<Worker> create(Map<String, dynamic> writeMap, String farmId) async {
    final data =
        await _client.from('workers').insert({...writeMap, 'farm_id': farmId}).select().single();
    return Worker.fromMap(data);
  }

  Future<Worker> update(String id, Map<String, dynamic> writeMap) async {
    final data = await _client.from('workers').update(writeMap).eq('id', id).select().single();
    return Worker.fromMap(data);
  }

  Future<List<WorkerPayment>> fetchPayments({required String workerId, required int page}) async {
    final data = await _client
        .from('worker_payments')
        .select()
        .eq('worker_id', workerId)
        .order('payment_date', ascending: false)
        .range(page * paymentPageSize, page * paymentPageSize + paymentPageSize - 1);
    return (data as List).map((row) => WorkerPayment.fromMap(row as Map<String, dynamic>)).toList();
  }

  Future<void> recordPayment(Map<String, dynamic> writeMap, String farmId) async {
    await _client.from('worker_payments').insert({...writeMap, 'farm_id': farmId});
  }
}
