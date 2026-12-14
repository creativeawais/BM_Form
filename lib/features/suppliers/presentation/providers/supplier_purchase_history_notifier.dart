import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/supplier_repository.dart';
import 'supplier_purchase_history_state.dart';

class SupplierPurchaseHistoryNotifier extends StateNotifier<SupplierPurchaseHistoryState> {
  SupplierPurchaseHistoryNotifier(this._repository, this._farmId, this._supplierId)
      : super(const SupplierPurchaseHistoryState()) {
    _loadFirstPage();
  }

  final SupplierRepository _repository;
  final String _farmId;
  final String _supplierId;
  int _page = 0;

  Future<void> _loadFirstPage() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final items = await _repository.fetchPurchases(
        farmId: _farmId,
        supplierId: _supplierId,
        page: 0,
      );
      _page = 0;
      state = SupplierPurchaseHistoryState(
        items: items,
        hasMore: items.length == SupplierRepository.purchasePageSize,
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
      final items = await _repository.fetchPurchases(
        farmId: _farmId,
        supplierId: _supplierId,
        page: nextPage,
      );
      _page = nextPage;
      state = state.copyWith(
        items: [...state.items, ...items],
        isLoadingMore: false,
        hasMore: items.length == SupplierRepository.purchasePageSize,
      );
    } catch (e) {
      state = state.copyWith(isLoadingMore: false, error: e);
    }
  }
}
