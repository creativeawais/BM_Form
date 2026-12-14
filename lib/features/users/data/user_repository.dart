import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/farm_user.dart';

class UserRepository {
  UserRepository(this._client);

  final SupabaseClient _client;

  Future<List<FarmUser>> fetchUsers() async {
    final data = await _client
        .from('profiles')
        .select()
        .order('created_at');

    return (data as List)
        .map((row) => FarmUser.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  /// Calls the create-user Edge Function -- the only way to create an auth
  /// user, since that needs the service_role key which never ships in the
  /// app itself.
  Future<void> createUser({
    required String fullName,
    required String email,
    String? phone,
    required String password,
    required String role,
  }) async {
    final response = await _client.functions.invoke(
      'create-user',
      body: {
        'full_name': fullName,
        'email': email,
        'phone': phone,
        'password': password,
        'role': role,
      },
    );

    if (response.status != 200) {
      final data = response.data;
      final message = data is Map ? data['error'] as String? : null;
      throw Exception(message ?? 'صارف شامل نہیں ہو سکا');
    }
  }

  Future<void> updateUser({
    required String userId,
    required String fullName,
    String? phone,
    required String role,
    required bool isActive,
  }) async {
    await _client.from('profiles').update({
      'full_name': fullName,
      'phone': phone,
      'role': role,
      'is_active': isActive,
    }).eq('id', userId);
  }

  Future<void> setActive(String userId, bool isActive) async {
    await _client
        .from('profiles')
        .update({'is_active': isActive})
        .eq('id', userId);
  }

  Future<String?> fetchPassword(String userId) async {
    final data = await _client
        .from('user_credentials')
        .select('password')
        .eq('user_id', userId)
        .maybeSingle();
    return data?['password'] as String?;
  }
}
