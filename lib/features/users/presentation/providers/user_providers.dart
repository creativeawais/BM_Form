import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/supabase_provider.dart';
import '../../data/user_repository.dart';
import '../../domain/farm_user.dart';

final userRepositoryProvider = Provider<UserRepository>((ref) {
  return UserRepository(ref.watch(supabaseClientProvider));
});

final farmUsersProvider = FutureProvider.autoDispose<List<FarmUser>>((ref) {
  return ref.watch(userRepositoryProvider).fetchUsers();
});
