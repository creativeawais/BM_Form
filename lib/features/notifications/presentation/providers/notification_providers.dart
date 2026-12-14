import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/supabase_provider.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/notification_repository.dart';
import 'notification_history_notifier.dart';
import 'notification_history_state.dart';

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepository(ref.watch(supabaseClientProvider));
});

final unreadNotificationCountProvider = FutureProvider.autoDispose<int>((ref) async {
  final farmId = ref.watch(currentProfileProvider).valueOrNull?.farmId;
  if (farmId == null) return 0;
  return ref.watch(notificationRepositoryProvider).fetchUnreadCount(farmId);
});

final notificationHistoryProvider =
    StateNotifierProvider.autoDispose<NotificationHistoryNotifier, NotificationHistoryState>((ref) {
  final farmId = ref.watch(currentProfileProvider).valueOrNull?.farmId ?? '';
  return NotificationHistoryNotifier(ref.watch(notificationRepositoryProvider), farmId);
});
