import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/milk_repository.dart';
import 'milk_history_state.dart';

class MilkHistoryNotifier extends StateNotifier<MilkHistoryState> {
  MilkHistoryNotifier(this._repository, this._animalId) : super(const MilkHistoryState()) {
    _loadFirstPage();
  }

  final MilkRepository _repository;
  final String _animalId;
  int _page = 0;

  Future<void> _loadFirstPage() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final items = await _repository.fetchForAnimal(animalId: _animalId, page: 0);
      _page = 0;
      state = MilkHistoryState(items: items, hasMore: items.length == MilkRepository.pageSize);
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
      final items = await _repository.fetchForAnimal(animalId: _animalId, page: nextPage);
      _page = nextPage;
      state = state.copyWith(
        items: [...state.items, ...items],
        isLoadingMore: false,
        hasMore: items.length == MilkRepository.pageSize,
      );
    } catch (e) {
      state = state.copyWith(isLoadingMore: false, error: e);
    }
  }
}
