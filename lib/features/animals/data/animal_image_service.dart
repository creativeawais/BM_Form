import 'package:supabase_flutter/supabase_flutter.dart';

/// Single place that turns a stored image_path into a displayable URL.
/// Used by the list, profile, and form screens so this logic never drifts.
class AnimalImageService {
  AnimalImageService(this._client);

  final SupabaseClient _client;

  static const _bucket = 'animal-images';

  /// [version] should be the owning animal's updatedAt -- the upload path is
  /// deterministic ("{farm_id}/{animal_id}.jpg"), so replacing a photo keeps
  /// the same URL. Without a cache-busting query param, cached_network_image
  /// (and any browser cache) would keep serving the old file forever.
  String? urlFor(String? path, {DateTime? version}) {
    if (path == null || path.isEmpty) return null;
    final base = _client.storage.from(_bucket).getPublicUrl(path);
    if (version == null) return base;
    final separator = base.contains('?') ? '&' : '?';
    return '$base${separator}v=${version.millisecondsSinceEpoch}';
  }
}
