import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/vaccination_repository.dart';
import 'vaccination_history_state.dart';

class VaccinationHistoryNotifier extends StateNotifier<VaccinationHistoryState> {
  VaccinationHistoryNotifier(this._repository, this._farmId) : super(const VaccinationHistoryState()) {
    _loadFirstPage();
  }

  final VaccinationRepository _repository;
  final String _farmId;
  int _page = 0;

  Future<void> _loadFirstPage() async {
    if (_farmId.isEmpty) return;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final items = await _repository.fetchHistory(farmId: _farmId, page: 0);
      _page = 0;
      state = VaccinationHistoryState(items: items, hasMore: items.length == VaccinationRepository.pageSize);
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
      final items = await _repository.fetchHistory(farmId: _farmId, page: nextPage);
      _page = nextPage;
      state = state.copyWith(
        items: [...state.items, ...items],
        isLoadingMore: false,
        hasMore: items.length == VaccinationRepository.pageSize,
      );
    } catch (e) {
      state = state.copyWith(isLoadingMore: false, error: e);
    }
  }
}
