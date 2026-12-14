import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/supabase_provider.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../sales/presentation/providers/sales_providers.dart';
import '../../data/customer_repository.dart';
import '../../domain/customer.dart';
import '../../domain/customer_balance.dart';
import '../../domain/customer_payment.dart';
import 'customer_sales_history_notifier.dart';
import 'customer_sales_history_state.dart';

final customerRepositoryProvider = Provider<CustomerRepository>((ref) {
  return CustomerRepository(ref.watch(supabaseClientProvider));
});

final customerSearchProvider = StateProvider.autoDispose<String>((ref) => '');

// Customers + their farm-wide balances, merged client-side -- same reasoning
// as suppliersWithBalanceProvider (the RPC doesn't carry phone, the table
// doesn't carry totals).
final customersWithBalanceProvider =
    FutureProvider.autoDispose<List<(Customer, CustomerBalance)>>((ref) async {
  final farmId = ref.watch(currentProfileProvider).valueOrNull?.farmId;
  if (farmId == null) return const [];
  final search = ref.watch(customerSearchProvider);
  final repo = ref.watch(customerRepositoryProvider);
  final customers = await repo.fetchCustomers(farmId: farmId, search: search);
  final balances = await repo.fetchBalances();
  final balanceById = {for (final b in balances) b.customerId: b};
  return [
    for (final c in customers) (c, balanceById[c.id] ?? CustomerBalance.zero),
  ];
});

final customerByIdProvider = FutureProvider.autoDispose.family<Customer, String>((ref, id) {
  return ref.watch(customerRepositoryProvider).getById(id);
});

final customerBalanceProvider =
    FutureProvider.autoDispose.family<CustomerBalance, String>((ref, customerId) async {
  final balances = await ref.watch(customerRepositoryProvider).fetchBalances();
  for (final b in balances) {
    if (b.customerId == customerId) return b;
  }
  return CustomerBalance.zero;
});

final customerSalesHistoryProvider = StateNotifierProvider.autoDispose
    .family<CustomerSalesHistoryNotifier, CustomerSalesHistoryState, String>((ref, customerId) {
  return CustomerSalesHistoryNotifier(ref.watch(salesRepositoryProvider), customerId);
});

final customerPaymentsProvider =
    FutureProvider.autoDispose.family<List<CustomerPayment>, String>((ref, customerId) {
  return ref.watch(customerRepositoryProvider).fetchPayments(customerId);
});

// Last 30 days, shift-wise -- matches the bounded-window convention used
// elsewhere (e.g. the animal profile's 30-day milk chart).
final customerDailyMilkHistoryProvider =
    FutureProvider.autoDispose.family<List<Map<String, dynamic>>, String>((ref, customerId) {
  final now = DateTime.now();
  return ref.watch(customerRepositoryProvider).fetchDailyMilkHistory(
        customerId: customerId,
        from: now.subtract(const Duration(days: 29)),
        to: now,
      );
});
