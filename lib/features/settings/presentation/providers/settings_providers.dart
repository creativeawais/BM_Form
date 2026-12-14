import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/supabase_provider.dart';
import '../../data/settings_repository.dart';

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository(ref.watch(supabaseClientProvider));
});

final farmInfoProvider = FutureProvider.autoDispose<FarmInfo>((ref) {
  return ref.watch(settingsRepositoryProvider).fetchFarmInfo();
});

final appSettingsProvider = FutureProvider.autoDispose<Map<String, String>>((ref) {
  return ref.watch(settingsRepositoryProvider).fetchAppSettings();
});

final farmLogoUrlProvider = FutureProvider.autoDispose<String?>((ref) async {
  final farm = await ref.watch(farmInfoProvider.future);
  if (farm.logoUrl == null || farm.logoUrl!.isEmpty) return null;
  return ref.watch(settingsRepositoryProvider).signedLogoUrl(farm.logoUrl!);
});
