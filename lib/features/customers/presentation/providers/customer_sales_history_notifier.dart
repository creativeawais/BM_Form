import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../sales/data/sales_repository.dart';
import 'customer_sales_history_state.dart';

class CustomerSalesHistoryNotifier extends StateNotifier<CustomerSalesHistoryState> {
  CustomerSalesHistoryNotifier(this._repository, this._customerId)
      : super(const CustomerSalesHistoryState()) {
    _loadFirstPage();
  }

  final SalesRepository _repository;
  final String _customerId;
  int _page = 0;

  Future<void> _loadFirstPage() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final items = await _repository.fetchForCustomer(customerId: _customerId, page: 0);
      _page = 0;
      state = CustomerSalesHistoryState(
        items: items,
        hasMore: items.length == SalesRepository.pageSize,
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
      final items = await _repository.fetchForCustomer(customerId: _customerId, page: nextPage);
      _page = nextPage;
      state = state.copyWith(
        items: [...state.items, ...items],
        isLoadingMore: false,
        hasMore: items.length == SalesRepository.pageSize,
      );
    } catch (e) {
      state = state.copyWith(isLoadingMore: false, error: e);
    }
  }
}
