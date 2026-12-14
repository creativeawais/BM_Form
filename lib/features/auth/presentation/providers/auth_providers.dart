import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/providers/supabase_provider.dart';
import '../../data/auth_repository.dart';
import '../../data/profile_repository.dart';
import '../../domain/user_profile.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final repository = AuthRepository(ref.watch(supabaseClientProvider));
  ref.onDispose(repository.dispose);
  return repository;
});

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepository(ref.watch(supabaseClientProvider));
});

/// Streams every auth state change (sign in, sign out, token refresh, and
/// the initial restored-session event on app startup).
final authStateProvider = StreamProvider<AuthState>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges;
});

/// The logged-in user's profiles row. Null when signed out.
final currentProfileProvider = FutureProvider<UserProfile?>((ref) async {
  ref.watch(authStateProvider);
  final userId = ref.watch(supabaseClientProvider).auth.currentUser?.id;
  if (userId == null) return null;
  return ref.watch(profileRepositoryProvider).fetchCurrentProfile();
});
