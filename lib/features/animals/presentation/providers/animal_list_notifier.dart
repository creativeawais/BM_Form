import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/animal_repository.dart';
import '../../domain/animal_filters.dart';
import 'animal_list_state.dart';

class AnimalListNotifier extends StateNotifier<AnimalListState> {
  AnimalListNotifier(this._repository, this._filters) : super(const AnimalListState()) {
    _loadFirstPage();
  }

  final AnimalRepository _repository;
  final AnimalFilters _filters;
  int _page = 0;

  Future<void> _loadFirstPage() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final items = await _repository.fetchPage(page: 0, filters: _filters);
      _page = 0;
      state = AnimalListState(
        items: items,
        hasMore: items.length == AnimalRepository.pageSize,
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
      final items = await _repository.fetchPage(page: nextPage, filters: _filters);
      _page = nextPage;
      state = state.copyWith(
        items: [...state.items, ...items],
        isLoadingMore: false,
        hasMore: items.length == AnimalRepository.pageSize,
      );
    } catch (e) {
      state = state.copyWith(isLoadingMore: false, error: e);
    }
  }
}
