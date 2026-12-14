import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/supplier.dart';
import '../domain/supplier_balance.dart';
import '../domain/supplier_payment.dart';
import '../domain/supplier_purchase.dart';

class SupplierRepository {
  SupplierRepository(this._client);

  final SupabaseClient _client;

  static const purchasePageSize = 20;
  static const _receiptsBucket = 'receipts';

  Future<List<Supplier>> fetchSuppliers({required String farmId, String? search}) async {
    var query = _client.from('suppliers').select().eq('farm_id', farmId);
    final s = search?.trim();
    if (s != null && s.isNotEmpty) {
      query = query.or('name.ilike.%$s%,company_name.ilike.%$s%');
    }
    final data = await query.order('name');
    return (data as List).map((row) => Supplier.fromMap(row as Map<String, dynamic>)).toList();
  }

  Future<Supplier> getById(String id) async {
    final data = await _client.from('suppliers').select().eq('id', id).single();
    return Supplier.fromMap(data);
  }

  /// Farm-wide, unpaginated -- one row per supplier regardless of purchase
  /// history (coalesced to 0 server-side), same bounded-list assumption as
  /// the animal/feed-rate lists elsewhere in the app.
  Future<List<SupplierBalance>> fetchBalances() async {
    final data = await _client.rpc('supplier_balances');
    return (data as List)
        .map((row) => SupplierBalance.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  Future<Supplier> create(Map<String, dynamic> writeMap, String farmId) async {
    final data =
        await _client.from('suppliers').insert({...writeMap, 'farm_id': farmId}).select().single();
    return Supplier.fromMap(data);
  }

  Future<Supplier> update(String id, Map<String, dynamic> writeMap) async {
    final data = await _client.from('suppliers').update(writeMap).eq('id', id).select().single();
    return Supplier.fromMap(data);
  }

  Future<List<SupplierPurchase>> fetchPurchases({
    required String farmId,
    String? supplierId,
    DateTime? dateFrom,
    DateTime? dateTo,
    required int page,
  }) async {
    // Reads the view (paid/remaining/status derived from supplier_payments)
    // -- writes below still target the base table.
    var query = _client.from('supplier_purchases_with_paid').select().eq('farm_id', farmId);
    if (supplierId != null) query = query.eq('supplier_id', supplierId);
    if (dateFrom != null) query = query.gte('purchase_date', SupplierPurchase.dateOnly(dateFrom));
    if (dateTo != null) query = query.lte('purchase_date', SupplierPurchase.dateOnly(dateTo));
    final data = await query
        .order('purchase_date', ascending: false)
        .range(page * purchasePageSize, page * purchasePageSize + purchasePageSize - 1);
    return (data as List)
        .map((row) => SupplierPurchase.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  Future<SupplierPurchase> createPurchase(Map<String, dynamic> writeMap, String farmId) async {
    final data = await _client
        .from('supplier_purchases')
        .insert({...writeMap, 'farm_id': farmId})
        .select()
        .single();
    return SupplierPurchase.fromMap(data);
  }

  Future<SupplierPurchase> updatePurchase(String id, Map<String, dynamic> writeMap) async {
    final data =
        await _client.from('supplier_purchases').update(writeMap).eq('id', id).select().single();
    return SupplierPurchase.fromMap(data);
  }

  Future<void> deletePurchase(String id) async {
    await _client.from('supplier_purchases').delete().eq('id', id);
  }

  Future<List<SupplierPayment>> fetchPayments(String supplierId) async {
    final data = await _client
        .from('supplier_payments')
        .select()
        .eq('supplier_id', supplierId)
        .order('payment_date', ascending: false);
    return (data as List)
        .map((row) => SupplierPayment.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  Future<void> recordPayment(Map<String, dynamic> writeMap, String farmId) async {
    await _client.from('supplier_payments').insert({...writeMap, 'farm_id': farmId});
  }

  /// Always the same path for a given purchase, so replacing a receipt
  /// overwrites the old file instead of orphaning it (same convention as
  /// animal photo uploads).
  Future<String> uploadReceipt({
    required String farmId,
    required String purchaseId,
    required File file,
  }) async {
    final path = '$farmId/$purchaseId.jpg';
    await _client.storage.from(_receiptsBucket).upload(
          path,
          file,
          fileOptions: const FileOptions(upsert: true),
        );
    return path;
  }

  Future<void> setReceiptUrl(String purchaseId, String? path) async {
    await _client.from('supplier_purchases').update({'receipt_url': path}).eq('id', purchaseId);
  }

  /// receipts is a private bucket (unlike animal-images), so viewing a
  /// receipt needs a signed URL rather than a public one.
  Future<String> signedReceiptUrl(String path) async {
    return _client.storage.from(_receiptsBucket).createSignedUrl(path, 3600);
  }
}
