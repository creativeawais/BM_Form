import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../dashboard/domain/date_range.dart';
import '../../data/treatment_repository.dart';
import '../../domain/treatment_filters.dart';
import 'treatment_list_state.dart';

class TreatmentListNotifier extends StateNotifier<TreatmentListState> {
  TreatmentListNotifier(this._repository, this._farmId, this._dateRange, this._filters)
      : super(const TreatmentListState()) {
    _loadFirstPage();
  }

  final TreatmentRepository _repository;
  final String _farmId;
  final DashboardDateRange _dateRange;
  final TreatmentFilters _filters;
  int _page = 0;

  Future<void> _loadFirstPage() async {
    if (_farmId.isEmpty) return;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final items = await _repository.fetchTreatments(
        farmId: _farmId,
        dateFrom: _dateRange.start,
        dateTo: _dateRange.end,
        filters: _filters,
        page: 0,
      );
      _page = 0;
      state = TreatmentListState(items: items, hasMore: items.length == TreatmentRepository.pageSize);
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
      final items = await _repository.fetchTreatments(
        farmId: _farmId,
        dateFrom: _dateRange.start,
        dateTo: _dateRange.end,
        filters: _filters,
        page: nextPage,
      );
      _page = nextPage;
      state = state.copyWith(
        items: [...state.items, ...items],
        isLoadingMore: false,
        hasMore: items.length == TreatmentRepository.pageSize,
      );
    } catch (e) {
      state = state.copyWith(isLoadingMore: false, error: e);
    }
  }
}
