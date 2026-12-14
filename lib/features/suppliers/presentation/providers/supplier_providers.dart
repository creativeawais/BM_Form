import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/supabase_provider.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/supplier_repository.dart';
import '../../domain/supplier.dart';
import '../../domain/supplier_balance.dart';
import '../../domain/supplier_payment.dart';
import 'supplier_purchase_history_notifier.dart';
import 'supplier_purchase_history_state.dart';

final supplierRepositoryProvider = Provider<SupplierRepository>((ref) {
  return SupplierRepository(ref.watch(supabaseClientProvider));
});

final supplierSearchProvider = StateProvider.autoDispose<String>((ref) => '');

// Suppliers + their farm-wide balances, merged client-side -- the balance
// RPC doesn't carry phone/company (list-card fields), and the table doesn't
// carry totals (RPC-only), so neither call alone is enough for the list card.
final suppliersWithBalanceProvider =
    FutureProvider.autoDispose<List<(Supplier, SupplierBalance)>>((ref) async {
  final farmId = ref.watch(currentProfileProvider).valueOrNull?.farmId;
  if (farmId == null) return const [];
  final search = ref.watch(supplierSearchProvider);
  final repo = ref.watch(supplierRepositoryProvider);
  final suppliers = await repo.fetchSuppliers(farmId: farmId, search: search);
  final balances = await repo.fetchBalances();
  final balanceById = {for (final b in balances) b.supplierId: b};
  return [
    for (final s in suppliers) (s, balanceById[s.id] ?? SupplierBalance.zero),
  ];
});

final supplierByIdProvider = FutureProvider.autoDispose.family<Supplier, String>((ref, id) {
  return ref.watch(supplierRepositoryProvider).getById(id);
});

final supplierBalanceProvider =
    FutureProvider.autoDispose.family<SupplierBalance, String>((ref, supplierId) async {
  final balances = await ref.watch(supplierRepositoryProvider).fetchBalances();
  for (final b in balances) {
    if (b.supplierId == supplierId) return b;
  }
  return SupplierBalance.zero;
});

final supplierPurchaseHistoryProvider = StateNotifierProvider.autoDispose
    .family<SupplierPurchaseHistoryNotifier, SupplierPurchaseHistoryState, String>((ref, supplierId) {
  final farmId = ref.watch(currentProfileProvider).valueOrNull?.farmId ?? '';
  return SupplierPurchaseHistoryNotifier(ref.watch(supplierRepositoryProvider), farmId, supplierId);
});

final supplierPaymentsProvider =
    FutureProvider.autoDispose.family<List<SupplierPayment>, String>((ref, supplierId) {
  return ref.watch(supplierRepositoryProvider).fetchPayments(supplierId);
});
