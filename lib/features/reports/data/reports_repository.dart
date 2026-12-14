import 'package:supabase_flutter/supabase_flutter.dart';

class ReportsRepository {
  ReportsRepository(this._client);

  final SupabaseClient _client;

  static String _d(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<Map<String, dynamic>> fetchMilkProduction(DateTime from, DateTime to) async {
    final data = await _client.rpc('report_milk_production', params: {'p_from': _d(from), 'p_to': _d(to)});
    return (data as Map).cast<String, dynamic>();
  }

  Future<Map<String, dynamic>> fetchMilkSales(DateTime from, DateTime to) async {
    final data = await _client.rpc('report_milk_sales', params: {'p_from': _d(from), 'p_to': _d(to)});
    return (data as Map).cast<String, dynamic>();
  }

  Future<Map<String, dynamic>> fetchExpenses(DateTime from, DateTime to) async {
    final data = await _client.rpc('report_expenses', params: {'p_from': _d(from), 'p_to': _d(to)});
    return (data as Map).cast<String, dynamic>();
  }

  Future<Map<String, dynamic>> fetchProfitLoss(DateTime from, DateTime to) async {
    final data = await _client.rpc('report_profit_loss', params: {'p_from': _d(from), 'p_to': _d(to)});
    return (data as Map).cast<String, dynamic>();
  }

  Future<List<Map<String, dynamic>>> fetchCustomerLedger(String customerId, DateTime from, DateTime to) async {
    final data = await _client.rpc('report_customer_ledger', params: {
      'p_customer_id': customerId, 'p_from': _d(from), 'p_to': _d(to),
    });
    return (data as List).cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> fetchSupplierLedger(String supplierId, DateTime from, DateTime to) async {
    final data = await _client.rpc('report_supplier_ledger', params: {
      'p_supplier_id': supplierId, 'p_from': _d(from), 'p_to': _d(to),
    });
    return (data as List).cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> fetchAnimalMilkRanking(DateTime from, DateTime to) async {
    final data = await _client.rpc('animal_milk_ranking', params: {'p_from': _d(from), 'p_to': _d(to)});
    return (data as List).cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> fetchAnimalProfitabilityAll() async {
    final data = await _client.rpc('animal_profitability_all');
    return (data as List).cast<Map<String, dynamic>>();
  }
}
