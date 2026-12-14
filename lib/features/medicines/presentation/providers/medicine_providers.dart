import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/supabase_provider.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/medicine_repository.dart';
import '../../domain/medicine.dart';

final medicineRepositoryProvider = Provider<MedicineRepository>((ref) {
  return MedicineRepository(ref.watch(supabaseClientProvider));
});

final medicinesProvider = FutureProvider.autoDispose<List<Medicine>>((ref) async {
  final farmId = ref.watch(currentProfileProvider).valueOrNull?.farmId;
  if (farmId == null) return const [];
  return ref.watch(medicineRepositoryProvider).fetchMedicines(farmId);
});

final medicineByIdProvider = FutureProvider.autoDispose.family<Medicine, String>((ref, id) {
  return ref.watch(medicineRepositoryProvider).getById(id);
});
