import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

class AuthRepository {
  AuthRepository(this._client) {
    // The GoTrue stream always emits an initial event (with the restored
    // session, if any) as soon as a listener attaches -- used to know when
    // startup session restoration has actually settled.
    _restoredSub = _client.auth.onAuthStateChange.listen((_) {
      _sessionRestored = true;
    });
  }

  final SupabaseClient _client;
  late final StreamSubscription<AuthState> _restoredSub;
  bool _sessionRestored = false;

  bool get sessionRestored => _sessionRestored;
  Session? get currentSession => _client.auth.currentSession;
  User? get currentUser => _client.auth.currentUser;
  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) {
    return _client.auth.signInWithPassword(email: email, password: password);
  }

  Future<void> signOut() => _client.auth.signOut();

  Future<void> sendPasswordReset(String email) {
    return _client.auth.resetPasswordForEmail(email);
  }

  void dispose() => _restoredSub.cancel();
}
