import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/supabase_provider.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/worker_repository.dart';
import '../../domain/worker.dart';
import '../../domain/worker_balance.dart';
import 'worker_payment_history_notifier.dart';
import 'worker_payment_history_state.dart';

final workerRepositoryProvider = Provider<WorkerRepository>((ref) {
  return WorkerRepository(ref.watch(supabaseClientProvider));
});

DateTime _currentMonth() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, 1);
}

final workerSelectedMonthProvider = StateProvider.autoDispose<DateTime>((ref) => _currentMonth());

final workersProvider = FutureProvider.autoDispose<List<Worker>>((ref) async {
  final farmId = ref.watch(currentProfileProvider).valueOrNull?.farmId;
  if (farmId == null) return const [];
  return ref.watch(workerRepositoryProvider).fetchWorkers(farmId);
});

final workerByIdProvider = FutureProvider.autoDispose.family<Worker, String>((ref, id) {
  return ref.watch(workerRepositoryProvider).getById(id);
});

final workerBalancesProvider = FutureProvider.autoDispose<List<WorkerBalance>>((ref) {
  final month = ref.watch(workerSelectedMonthProvider);
  return ref.watch(workerRepositoryProvider).fetchBalances(month);
});

final workerBalanceProvider =
    FutureProvider.autoDispose.family<WorkerBalance, String>((ref, workerId) async {
  final balances = await ref.watch(workerBalancesProvider.future);
  for (final b in balances) {
    if (b.workerId == workerId) return b;
  }
  return WorkerBalance.zero;
});

final workerPaymentHistoryProvider = StateNotifierProvider.autoDispose
    .family<WorkerPaymentHistoryNotifier, WorkerPaymentHistoryState, String>((ref, workerId) {
  return WorkerPaymentHistoryNotifier(ref.watch(workerRepositoryProvider), workerId);
});
