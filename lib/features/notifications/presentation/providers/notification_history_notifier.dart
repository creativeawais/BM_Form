import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/notification_repository.dart';
import 'notification_history_state.dart';

class NotificationHistoryNotifier extends StateNotifier<NotificationHistoryState> {
  NotificationHistoryNotifier(this._repository, this._farmId) : super(const NotificationHistoryState()) {
    _loadFirstPage();
  }

  final NotificationRepository _repository;
  final String _farmId;
  int _page = 0;

  Future<void> _loadFirstPage() async {
    if (_farmId.isEmpty) return;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final items = await _repository.fetchNotifications(farmId: _farmId, page: 0);
      _page = 0;
      state = NotificationHistoryState(items: items, hasMore: items.length == NotificationRepository.pageSize);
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
      final items = await _repository.fetchNotifications(farmId: _farmId, page: nextPage);
      _page = nextPage;
      state = state.copyWith(
        items: [...state.items, ...items],
        isLoadingMore: false,
        hasMore: items.length == NotificationRepository.pageSize,
      );
    } catch (e) {
      state = state.copyWith(isLoadingMore: false, error: e);
    }
  }

  void markReadLocally(String id) {
    state = state.copyWith(
      items: [
        for (final n in state.items) if (n.id == id) n.copyWith(isRead: true) else n,
      ],
    );
  }

  void markAllReadLocally() {
    state = state.copyWith(items: [for (final n in state.items) n.copyWith(isRead: true)]);
  }
}
