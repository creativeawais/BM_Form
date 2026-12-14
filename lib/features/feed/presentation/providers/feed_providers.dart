import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/supabase_provider.dart';
import '../../../animals/domain/animal.dart';
import '../../../animals/presentation/providers/animal_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/feed_repository.dart';
import '../../domain/animal_feed_cost_breakdown.dart';
import '../../domain/feed_entry.dart';
import '../../domain/feed_rate.dart';
import 'feed_history_notifier.dart';
import 'feed_history_state.dart';

final feedRepositoryProvider = Provider<FeedRepository>((ref) {
  return FeedRepository(ref.watch(supabaseClientProvider));
});

DateTime _today() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}

// Shared across the daily entry screen and the records screen's "روزانہ" tab
// on purpose -- tapping an animal there, or the missing-animals shortcut,
// should land on the entry screen already showing that same date.
final feedSelectedDateProvider = StateProvider<DateTime>((ref) => _today());

final activeFeedAnimalsProvider = FutureProvider<List<Animal>>((ref) async {
  final farmId = ref.watch(currentProfileProvider).valueOrNull?.farmId;
  if (farmId == null) return const [];
  return ref.watch(animalRepositoryProvider).fetchAllActiveAnimals(farmId);
});

final feedActiveRatesProvider = FutureProvider<List<FeedRate>>((ref) async {
  final farmId = ref.watch(currentProfileProvider).valueOrNull?.farmId;
  if (farmId == null) return const [];
  return ref.watch(feedRepositoryProvider).fetchActiveRates(farmId);
});

final feedEntriesForDateProvider =
    FutureProvider.family<List<FeedEntry>, DateTime>((ref, date) async {
  final farmId = ref.watch(currentProfileProvider).valueOrNull?.farmId;
  if (farmId == null) return const [];
  return ref.watch(feedRepositoryProvider).fetchForDate(farmId: farmId, date: date);
});

final feedHistoryProvider =
    StateNotifierProvider.autoDispose.family<FeedHistoryNotifier, FeedHistoryState, String>(
  (ref, animalId) => FeedHistoryNotifier(ref.watch(feedRepositoryProvider), animalId),
);

final animalFeedCostBreakdownProvider =
    FutureProvider.autoDispose.family<List<AnimalFeedCostBreakdown>, String>(
  (ref, animalId) => ref.watch(feedRepositoryProvider).fetchAnimalCostBreakdown(animalId),
);
