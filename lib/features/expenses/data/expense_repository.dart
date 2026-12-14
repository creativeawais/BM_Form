import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/expense.dart';
import '../domain/expense_category.dart';
import '../domain/expense_filters.dart';

class ExpenseRepository {
  ExpenseRepository(this._client);

  final SupabaseClient _client;

  static const pageSize = 20;
  static const _receiptsBucket = 'receipts';

  Future<List<Expense>> fetchExpenses({
    required String farmId,
    required DateTime dateFrom,
    required DateTime dateTo,
    ExpenseFilters filters = const ExpenseFilters(),
    required int page,
  }) async {
    var query = _client
        .from('expenses')
        .select()
        .eq('farm_id', farmId)
        .isFilter('deleted_at', null)
        .gte('expense_date', Expense.dateOnly(dateFrom))
        .lte('expense_date', Expense.dateOnly(dateTo));
    if (filters.categoryId != null) query = query.eq('category_id', filters.categoryId!);
    if (filters.animalId != null) query = query.eq('animal_id', filters.animalId!);
    if (filters.paymentMethod != null) query = query.eq('payment_method', filters.paymentMethod!);
    if (filters.minAmount != null) query = query.gte('amount', filters.minAmount!);
    if (filters.maxAmount != null) query = query.lte('amount', filters.maxAmount!);

    final data = await query
        .order('expense_date', ascending: false)
        .range(page * pageSize, page * pageSize + pageSize - 1);
    return (data as List).map((row) => Expense.fromMap(row as Map<String, dynamic>)).toList();
  }

  /// Minimal columns, unpaginated -- backs the summary card's total + compact
  /// per-category breakdown for the selected date range (and, same as the
  /// list itself, the active filters). Bounded by design: a farm's expense
  /// count for a date range (typically a month) is small.
  Future<List<(String categoryId, double amount)>> fetchAmountsForRange({
    required String farmId,
    required DateTime dateFrom,
    required DateTime dateTo,
    ExpenseFilters filters = const ExpenseFilters(),
  }) async {
    var query = _client
        .from('expenses')
        .select('category_id, amount')
        .eq('farm_id', farmId)
        .isFilter('deleted_at', null)
        .gte('expense_date', Expense.dateOnly(dateFrom))
        .lte('expense_date', Expense.dateOnly(dateTo));
    if (filters.categoryId != null) query = query.eq('category_id', filters.categoryId!);
    if (filters.animalId != null) query = query.eq('animal_id', filters.animalId!);
    if (filters.paymentMethod != null) query = query.eq('payment_method', filters.paymentMethod!);
    if (filters.minAmount != null) query = query.gte('amount', filters.minAmount!);
    if (filters.maxAmount != null) query = query.lte('amount', filters.maxAmount!);

    final data = await query;
    return (data as List).map((row) {
      final m = row as Map<String, dynamic>;
      return (m['category_id'] as String, (m['amount'] as num).toDouble());
    }).toList();
  }

  /// Unpaginated -- one animal's lifetime linked expenses is a small,
  /// bounded set (same reasoning as the feed cost breakdown).
  Future<List<Expense>> fetchForAnimal(String animalId) async {
    final data = await _client
        .from('expenses')
        .select()
        .eq('animal_id', animalId)
        .isFilter('deleted_at', null)
        .order('expense_date', ascending: false);
    return (data as List).map((row) => Expense.fromMap(row as Map<String, dynamic>)).toList();
  }

  Future<Expense> create(Map<String, dynamic> writeMap, String farmId) async {
    final data =
        await _client.from('expenses').insert({...writeMap, 'farm_id': farmId}).select().single();
    return Expense.fromMap(data);
  }

  Future<Expense> update(String id, Map<String, dynamic> writeMap) async {
    final data = await _client.from('expenses').update(writeMap).eq('id', id).select().single();
    return Expense.fromMap(data);
  }

  Future<void> softDelete(String id) async {
    await _client
        .from('expenses')
        .update({'deleted_at': DateTime.now().toUtc().toIso8601String()})
        .eq('id', id);
  }

  Future<List<ExpenseCategory>> fetchCategories({
    required String farmId,
    bool includeInactive = false,
  }) async {
    var query = _client.from('expense_categories').select().eq('farm_id', farmId);
    if (!includeInactive) query = query.eq('is_active', true);
    final data = await query.order('name_urdu');
    return (data as List)
        .map((row) => ExpenseCategory.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  Future<ExpenseCategory> createCategory(String nameUrdu, String farmId) async {
    final nameKey = nameUrdu.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '_');
    final data = await _client
        .from('expense_categories')
        .insert({
          'farm_id': farmId,
          'name_urdu': nameUrdu.trim(),
          'name_key': nameKey,
          'is_default': false,
          'is_active': true,
        })
        .select()
        .single();
    return ExpenseCategory.fromMap(data);
  }

  Future<void> renameCategory(String id, String nameUrdu) async {
    await _client.from('expense_categories').update({'name_urdu': nameUrdu.trim()}).eq('id', id);
  }

  Future<void> setCategoryActive(String id, bool isActive) async {
    await _client.from('expense_categories').update({'is_active': isActive}).eq('id', id);
  }

  /// Categories with existing expenses can't be safely deleted -- returns
  /// true if the category had expenses and was deactivated instead of deleted.
  Future<bool> deleteOrDeactivateCategory(String id) async {
    final inUse = await _client.from('expenses').select('id').eq('category_id', id).limit(1);
    if ((inUse as List).isNotEmpty) {
      await setCategoryActive(id, false);
      return true;
    }
    await _client.from('expense_categories').delete().eq('id', id);
    return false;
  }

  Future<String> uploadReceipt({
    required String farmId,
    required String expenseId,
    required File file,
  }) async {
    final path = '$farmId/$expenseId.jpg';
    await _client.storage.from(_receiptsBucket).upload(
          path,
          file,
          fileOptions: const FileOptions(upsert: true),
        );
    return path;
  }
}
