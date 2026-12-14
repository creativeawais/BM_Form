import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/milk_sale.dart';
import '../domain/milk_sale_filters.dart';

class SalesRepository {
  SalesRepository(this._client);

  final SupabaseClient _client;

  static const pageSize = 20;

  Future<List<MilkSale>> fetchSales({
    required String farmId,
    required DateTime dateFrom,
    required DateTime dateTo,
    MilkSaleFilters filters = const MilkSaleFilters(),
    required int page,
  }) async {
    var query = _client
        .from('milk_sales')
        .select()
        .eq('farm_id', farmId)
        .gte('sale_date', MilkSale.dateOnly(dateFrom))
        .lte('sale_date', MilkSale.dateOnly(dateTo));
    if (filters.customerId != null) query = query.eq('customer_id', filters.customerId!);
    if (filters.paymentStatus != null) query = query.eq('payment_status', filters.paymentStatus!);
    if (filters.paymentMethod != null) query = query.eq('payment_method', filters.paymentMethod!);

    final data = await query
        .order('sale_date', ascending: false)
        .range(page * pageSize, page * pageSize + pageSize - 1);
    return (data as List).map((row) => MilkSale.fromMap(row as Map<String, dynamic>)).toList();
  }

  /// Minimal columns, unpaginated -- backs the summary card for the selected
  /// date range + active filters (bounded: a farm's sale count per range is small).
  Future<List<Map<String, dynamic>>> fetchAmountsForRange({
    required String farmId,
    required DateTime dateFrom,
    required DateTime dateTo,
    MilkSaleFilters filters = const MilkSaleFilters(),
  }) async {
    var query = _client
        .from('milk_sales')
        .select('quantity, total_amount, received_amount')
        .eq('farm_id', farmId)
        .gte('sale_date', MilkSale.dateOnly(dateFrom))
        .lte('sale_date', MilkSale.dateOnly(dateTo));
    if (filters.customerId != null) query = query.eq('customer_id', filters.customerId!);
    if (filters.paymentStatus != null) query = query.eq('payment_status', filters.paymentStatus!);
    if (filters.paymentMethod != null) query = query.eq('payment_method', filters.paymentMethod!);

    final data = await query;
    return (data as List).cast<Map<String, dynamic>>();
  }

  /// Unpaginated per-customer sales for the ledger/statement view -- bounded
  /// by the caller's own date range.
  Future<List<MilkSale>> fetchForCustomer({
    required String customerId,
    DateTime? dateFrom,
    DateTime? dateTo,
    int? page,
  }) async {
    var query = _client.from('milk_sales').select().eq('customer_id', customerId);
    if (dateFrom != null) query = query.gte('sale_date', MilkSale.dateOnly(dateFrom));
    if (dateTo != null) query = query.lte('sale_date', MilkSale.dateOnly(dateTo));

    var ordered = query.order('sale_date', ascending: false);
    if (page != null) {
      ordered = ordered.range(page * pageSize, page * pageSize + pageSize - 1);
    }
    final data = await ordered;
    return (data as List).map((row) => MilkSale.fromMap(row as Map<String, dynamic>)).toList();
  }

  Future<MilkSale> create(Map<String, dynamic> writeMap, String farmId) async {
    final data =
        await _client.from('milk_sales').insert({...writeMap, 'farm_id': farmId}).select().single();
    return MilkSale.fromMap(data);
  }

  Future<MilkSale> update(String id, Map<String, dynamic> writeMap) async {
    final data = await _client.from('milk_sales').update(writeMap).eq('id', id).select().single();
    return MilkSale.fromMap(data);
  }

  Future<void> delete(String id) async {
    await _client.from('milk_sales').delete().eq('id', id);
  }
}
