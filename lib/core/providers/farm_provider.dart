import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'supabase_provider.dart';

/// Current user's farm name, used on export headers and the settings screen.
/// RLS on `farms` already scopes rows to `current_farm_id()`, so this is
/// always exactly one row.
final farmNameProvider = FutureProvider.autoDispose<String>((ref) async {
  final client = ref.watch(supabaseClientProvider);
  final row = await client.from('farms').select('name').maybeSingle();
  return (row?['name'] as String?) ?? '';
});
