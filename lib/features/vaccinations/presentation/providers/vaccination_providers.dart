import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/supabase_provider.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/vaccination_repository.dart';
import '../../domain/vaccination.dart';
import 'vaccination_history_notifier.dart';
import 'vaccination_history_state.dart';

final vaccinationRepositoryProvider = Provider<VaccinationRepository>((ref) {
  return VaccinationRepository(ref.watch(supabaseClientProvider));
});

final upcomingVaccinationsProvider = FutureProvider.autoDispose<List<Vaccination>>((ref) async {
  final farmId = ref.watch(currentProfileProvider).valueOrNull?.farmId;
  if (farmId == null) return const [];
  return ref.watch(vaccinationRepositoryProvider).fetchUpcoming(farmId);
});

final vaccinationHistoryProvider =
    StateNotifierProvider.autoDispose<VaccinationHistoryNotifier, VaccinationHistoryState>((ref) {
  final farmId = ref.watch(currentProfileProvider).valueOrNull?.farmId ?? '';
  return VaccinationHistoryNotifier(ref.watch(vaccinationRepositoryProvider), farmId);
});

final vaccinationByIdProvider = FutureProvider.autoDispose.family<Vaccination, String>((ref, id) {
  return ref.watch(vaccinationRepositoryProvider).getById(id);
});

final animalVaccinationsProvider =
    FutureProvider.autoDispose.family<List<Vaccination>, String>((ref, animalId) {
  return ref.watch(vaccinationRepositoryProvider).fetchForAnimal(animalId);
});
