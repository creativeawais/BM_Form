import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/customer.dart';
import '../domain/customer_balance.dart';
import '../domain/customer_payment.dart';

class CustomerRepository {
  CustomerRepository(this._client);

  final SupabaseClient _client;

  Future<List<Customer>> fetchCustomers({required String farmId, String? search}) async {
    var query = _client.from('customers').select().eq('farm_id', farmId);
    final s = search?.trim();
    if (s != null && s.isNotEmpty) {
      query = query.or('name.ilike.%$s%,phone.ilike.%$s%');
    }
    final data = await query.order('name');
    return (data as List).map((row) => Customer.fromMap(row as Map<String, dynamic>)).toList();
  }

  Future<Customer> getById(String id) async {
    final data = await _client.from('customers').select().eq('id', id).single();
    return Customer.fromMap(data);
  }

  /// Farm-wide, unpaginated -- same bounded-list assumption as supplier balances.
  Future<List<CustomerBalance>> fetchBalances() async {
    final data = await _client.rpc('customer_balances');
    return (data as List)
        .map((row) => CustomerBalance.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  Future<Customer> create(Map<String, dynamic> writeMap, String farmId) async {
    final data = await _client
        .from('customers')
        .insert({...writeMap, 'farm_id': farmId})
        .select()
        .single();
    return Customer.fromMap(data);
  }

  Future<Customer> update(String id, Map<String, dynamic> writeMap) async {
    final data = await _client.from('customers').update(writeMap).eq('id', id).select().single();
    return Customer.fromMap(data);
  }

  Future<List<CustomerPayment>> fetchPayments(
    String customerId, {
    DateTime? dateFrom,
    DateTime? dateTo,
  }) async {
    var query = _client.from('customer_payments').select().eq('customer_id', customerId);
    if (dateFrom != null) query = query.gte('payment_date', CustomerPayment.dateOnly(dateFrom));
    if (dateTo != null) query = query.lte('payment_date', CustomerPayment.dateOnly(dateTo));
    final data = await query.order('payment_date', ascending: false);
    return (data as List)
        .map((row) => CustomerPayment.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  Future<void> recordPayment(Map<String, dynamic> writeMap, String farmId) async {
    await _client.from('customer_payments').insert({...writeMap, 'farm_id': farmId});
  }

  /// recalc_sale_received() picks up the change automatically if this
  /// payment is linked to a sale -- no manual balance recalculation needed.
  Future<void> updatePayment(String id, Map<String, dynamic> writeMap) async {
    await _client.from('customer_payments').update(writeMap).eq('id', id);
  }

  Future<void> deletePayment(String id) async {
    await _client.from('customer_payments').delete().eq('id', id);
  }

  static String _dateOnly(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Shift-wise (morning/afternoon/evening) daily breakdown for the
  /// customer's profile screen -- aggregated server-side by
  /// customer_daily_milk_history().
  Future<List<Map<String, dynamic>>> fetchDailyMilkHistory({
    required String customerId,
    required DateTime from,
    required DateTime to,
  }) async {
    final data = await _client.rpc('customer_daily_milk_history', params: {
      'p_customer_id': customerId,
      'p_from': _dateOnly(from),
      'p_to': _dateOnly(to),
    });
    return (data as List).cast<Map<String, dynamic>>();
  }
}
