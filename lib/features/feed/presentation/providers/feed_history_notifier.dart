import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/feed_repository.dart';
import 'feed_history_state.dart';

class FeedHistoryNotifier extends StateNotifier<FeedHistoryState> {
  FeedHistoryNotifier(this._repository, this._animalId) : super(const FeedHistoryState()) {
    _loadFirstPage();
  }

  final FeedRepository _repository;
  final String _animalId;
  int _page = 0;

  Future<void> _loadFirstPage() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final items = await _repository.fetchForAnimal(animalId: _animalId, page: 0);
      _page = 0;
      state = FeedHistoryState(items: items, hasMore: items.length == FeedRepository.pageSize);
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
        hasMore: items.length == FeedRepository.pageSize,
      );
    } catch (e) {
      state = state.copyWith(isLoadingMore: false, error: e);
    }
  }
}
