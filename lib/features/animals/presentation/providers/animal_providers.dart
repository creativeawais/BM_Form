import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/supabase_provider.dart';
import '../../data/animal_image_service.dart';
import '../../data/animal_repository.dart';
import '../../domain/animal.dart';
import '../../domain/animal_filters.dart';
import '../../domain/animal_profitability.dart';
import 'animal_list_notifier.dart';
import 'animal_list_state.dart';

final animalRepositoryProvider = Provider<AnimalRepository>((ref) {
  return AnimalRepository(ref.watch(supabaseClientProvider));
});

final animalImageServiceProvider = Provider<AnimalImageService>((ref) {
  return AnimalImageService(ref.watch(supabaseClientProvider));
});

// Not autoDispose on purpose: this is the "جانور" bottom-nav branch's state,
// and StatefulShellRoute keeps branches alive across tab switches -- filters
// (and the fetched list below) should survive switching tabs and back, same
// as the dashboard's date range does.
final animalFiltersProvider = StateProvider<AnimalFilters>((ref) {
  return const AnimalFilters();
});

final animalListProvider = StateNotifierProvider<AnimalListNotifier, AnimalListState>((ref) {
  final filters = ref.watch(animalFiltersProvider);
  return AnimalListNotifier(ref.watch(animalRepositoryProvider), filters);
});

final animalByIdProvider = FutureProvider.autoDispose.family<Animal, String>((ref, id) {
  return ref.watch(animalRepositoryProvider).getById(id);
});

final animalBreedsProvider = FutureProvider.autoDispose<List<String>>((ref) {
  return ref.watch(animalRepositoryProvider).fetchDistinctBreeds();
});

final animalProfitabilityProvider =
    FutureProvider.autoDispose.family<AnimalProfitability, String>((ref, animalId) {
  return ref.watch(animalRepositoryProvider).fetchProfitability(animalId);
});
