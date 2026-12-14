import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/worker_repository.dart';
import 'worker_payment_history_state.dart';

class WorkerPaymentHistoryNotifier extends StateNotifier<WorkerPaymentHistoryState> {
  WorkerPaymentHistoryNotifier(this._repository, this._workerId)
      : super(const WorkerPaymentHistoryState()) {
    _loadFirstPage();
  }

  final WorkerRepository _repository;
  final String _workerId;
  int _page = 0;

  Future<void> _loadFirstPage() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final items = await _repository.fetchPayments(workerId: _workerId, page: 0);
      _page = 0;
      state = WorkerPaymentHistoryState(
        items: items,
        hasMore: items.length == WorkerRepository.paymentPageSize,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e);
    }
  }

  Future<void> refresh() => _loadFirstPage();

  Future<void> loadMore() async {
    if (state.isLoadingMore || state.isLoading || !state.hasMore) return;
    state = state.copyWith(isLoadingMore: true, clearError: true);
    try {
      final nextPage = _page + 1;
      final items = await _repository.fetchPayments(workerId: _workerId, page: nextPage);
      _page = nextPage;
      state = state.copyWith(
        items: [...state.items, ...items],
        isLoadingMore: false,
        hasMore: items.length == WorkerRepository.paymentPageSize,
      );
    } catch (e) {
      state = state.copyWith(isLoadingMore: false, error: e);
    }
  }
}
