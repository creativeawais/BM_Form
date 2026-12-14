import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_strings.dart';
import '../../data/feed_repository.dart';
import 'feed_providers.dart';

enum BulkFeedSaveStatus { idle, saving, success }

class BulkFeedSaveState {
  const BulkFeedSaveState({this.status = BulkFeedSaveStatus.idle, this.errorMessage});

  final BulkFeedSaveStatus status;
  final String? errorMessage;

  bool get isSaving => status == BulkFeedSaveStatus.saving;

  BulkFeedSaveState copyWith({
    BulkFeedSaveStatus? status,
    String? errorMessage,
    bool clearError = false,
  }) {
    return BulkFeedSaveState(
      status: status ?? this.status,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class BulkFeedEntryController extends StateNotifier<BulkFeedSaveState> {
  BulkFeedEntryController(this._repository) : super(const BulkFeedSaveState());

  final FeedRepository _repository;

  Future<void> saveAll(List<Map<String, dynamic>> writeMaps) async {
    if (writeMaps.isEmpty) return;
    state = state.copyWith(status: BulkFeedSaveStatus.saving, clearError: true);
    try {
      await _repository.upsertMany(writeMaps);
      state = state.copyWith(status: BulkFeedSaveStatus.success);
    } catch (_) {
      state = state.copyWith(status: BulkFeedSaveStatus.idle, errorMessage: AppStrings.genericError);
    }
  }

  void reset() => state = const BulkFeedSaveState();
}

final bulkFeedEntryControllerProvider =
    StateNotifierProvider.autoDispose<BulkFeedEntryController, BulkFeedSaveState>((ref) {
  return BulkFeedEntryController(ref.watch(feedRepositoryProvider));
});
