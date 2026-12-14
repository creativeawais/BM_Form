import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

class FarmInfo {
  const FarmInfo({
    required this.id,
    required this.name,
    this.ownerName,
    this.phone,
    this.address,
    this.logoUrl,
    this.defaultMilkPrice,
  });

  factory FarmInfo.fromMap(Map<String, dynamic> map) {
    return FarmInfo(
      id: map['id'] as String,
      name: map['name'] as String? ?? '',
      ownerName: map['owner_name'] as String?,
      phone: map['phone'] as String?,
      address: map['address'] as String?,
      logoUrl: map['logo_url'] as String?,
      defaultMilkPrice:
          map['default_milk_price'] != null ? (map['default_milk_price'] as num).toDouble() : null,
    );
  }

  final String id;
  final String name;
  final String? ownerName;
  final String? phone;
  final String? address;
  final String? logoUrl;
  final double? defaultMilkPrice;
}

class SettingsRepository {
  SettingsRepository(this._client);

  final SupabaseClient _client;

  static const _logoBucket = 'farm-logo';

  Future<FarmInfo> fetchFarmInfo() async {
    final row = await _client.from('farms').select().single();
    return FarmInfo.fromMap(row);
  }

  Future<void> updateFarmInfo({
    required String farmId,
    required String name,
    String? ownerName,
    String? phone,
    String? address,
    double? defaultMilkPrice,
  }) async {
    await _client.from('farms').update({
      'name': name,
      'owner_name': ownerName,
      'phone': phone,
      'address': address,
      'default_milk_price': defaultMilkPrice,
    }).eq('id', farmId);
  }

  Future<String> uploadLogo({required String farmId, required File file}) async {
    final path = '$farmId/logo.jpg';
    await _client.storage.from(_logoBucket).upload(
          path,
          file,
          fileOptions: const FileOptions(upsert: true),
        );
    await _client.from('farms').update({'logo_url': path}).eq('id', farmId);
    return path;
  }

  Future<String> signedLogoUrl(String path) {
    return _client.storage.from(_logoBucket).createSignedUrl(path, 3600);
  }

  Future<Map<String, String>> fetchAppSettings() async {
    final rows = await _client.from('app_settings').select('key, value');
    return {for (final row in rows as List) row['key'] as String: row['value'] as String};
  }

  Future<void> upsertAppSetting({required String farmId, required String key, required String value}) async {
    await _client.from('app_settings').upsert(
      {'farm_id': farmId, 'key': key, 'value': value},
      onConflict: 'farm_id,key',
    );
  }

  /// Auth.updateUser() must be called by the caller first (it needs the
  /// authenticated client directly) -- this only syncs the plaintext mirror
  /// row that the admin "view password" screen reads from.
  Future<void> syncOwnPasswordCredential(String newPassword) async {
    await _client.rpc('sync_own_password_credential', params: {'p_password': newPassword});
  }
}
