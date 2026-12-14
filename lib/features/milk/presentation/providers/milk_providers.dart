import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/supabase_provider.dart';
import '../../../animals/domain/animal.dart';
import '../../../animals/presentation/providers/animal_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/milk_repository.dart';
import '../../domain/milk_animal_stats.dart';
import '../../domain/milk_collective_entry.dart';
import '../../domain/milk_entry.dart';
import 'milk_history_notifier.dart';
import 'milk_history_state.dart';

final milkRepositoryProvider = Provider<MilkRepository>((ref) {
  return MilkRepository(ref.watch(supabaseClientProvider));
});

DateTime _today() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}

// Shared across the bulk-entry screen and the records screen's "روزانہ" tab
// on purpose -- tapping a missing-animal shortcut from records should land
// on the bulk-entry screen already showing that same date.
final milkSelectedDateProvider = StateProvider<DateTime>((ref) => _today());

final milkingAnimalsProvider = FutureProvider<List<Animal>>((ref) async {
  final farmId = ref.watch(currentProfileProvider).valueOrNull?.farmId;
  if (farmId == null) return const [];
  return ref.watch(animalRepositoryProvider).fetchAllMilkingAnimals(farmId);
});

final milkEntriesForDateProvider =
    FutureProvider.family<List<MilkEntry>, DateTime>((ref, date) async {
  final farmId = ref.watch(currentProfileProvider).valueOrNull?.farmId;
  if (farmId == null) return const [];
  return ref.watch(milkRepositoryProvider).fetchForDate(farmId: farmId, date: date);
});

final milkCollectiveEntryForDateProvider =
    FutureProvider.family<MilkCollectiveEntry?, DateTime>((ref, date) async {
  final farmId = ref.watch(currentProfileProvider).valueOrNull?.farmId;
  if (farmId == null) return null;
  return ref.watch(milkRepositoryProvider).fetchCollectiveForDate(farmId: farmId, date: date);
});

final milkHistoryProvider =
    StateNotifierProvider.autoDispose.family<MilkHistoryNotifier, MilkHistoryState, String>(
  (ref, animalId) => MilkHistoryNotifier(ref.watch(milkRepositoryProvider), animalId),
);

final animalMilkStatsProvider = FutureProvider.autoDispose.family<MilkAnimalStats, String>(
  (ref, animalId) => ref.watch(milkRepositoryProvider).fetchAnimalStats(animalId),
);

final animalMilkLast30DaysProvider =
    FutureProvider.autoDispose.family<List<MilkEntry>, String>(
  (ref, animalId) => ref.watch(milkRepositoryProvider).fetchLast30Days(animalId),
);
