import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_strings.dart';
import '../../data/milk_repository.dart';
import 'milk_providers.dart';

enum BulkMilkSaveStatus { idle, saving, success }

class BulkMilkSaveState {
  const BulkMilkSaveState({this.status = BulkMilkSaveStatus.idle, this.errorMessage});

  final BulkMilkSaveStatus status;
  final String? errorMessage;

  bool get isSaving => status == BulkMilkSaveStatus.saving;

  BulkMilkSaveState copyWith({
    BulkMilkSaveStatus? status,
    String? errorMessage,
    bool clearError = false,
  }) {
    return BulkMilkSaveState(
      status: status ?? this.status,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class BulkMilkEntryController extends StateNotifier<BulkMilkSaveState> {
  BulkMilkEntryController(this._repository) : super(const BulkMilkSaveState());

  final MilkRepository _repository;

  Future<void> saveAll(
    List<Map<String, dynamic>> writeMaps, {
    Map<String, dynamic>? collectiveWriteMap,
  }) async {
    if (writeMaps.isEmpty && collectiveWriteMap == null) return;
    state = state.copyWith(status: BulkMilkSaveStatus.saving, clearError: true);
    try {
      if (writeMaps.isNotEmpty) {
        await _repository.upsertMany(writeMaps);
      }
      if (collectiveWriteMap != null) {
        await _repository.upsertCollective(collectiveWriteMap);
      }
      state = state.copyWith(status: BulkMilkSaveStatus.success);
    } catch (_) {
      state = state.copyWith(status: BulkMilkSaveStatus.idle, errorMessage: AppStrings.genericError);
    }
  }

  void reset() => state = const BulkMilkSaveState();
}

final bulkMilkEntryControllerProvider =
    StateNotifierProvider.autoDispose<BulkMilkEntryController, BulkMilkSaveState>((ref) {
  return BulkMilkEntryController(ref.watch(milkRepositoryProvider));
});
