import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/error_state_view.dart';
import '../../../core/widgets/skeleton_box.dart';
import '../../auth/presentation/providers/auth_providers.dart';
import '../../vaccinations/presentation/providers/vaccination_providers.dart';
import '../domain/app_notification.dart';
import 'notification_display.dart';
import 'providers/notification_history_state.dart';
import 'providers/notification_providers.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final nearBottom = _scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200;
    if (nearBottom) {
      ref.read(notificationHistoryProvider.notifier).loadMore();
    }
  }

  Future<void> _markAllRead() async {
    final farmId = ref.read(currentProfileProvider).valueOrNull?.farmId;
    if (farmId == null) return;
    await ref.read(notificationRepositoryProvider).markAllRead(farmId);
    ref.read(notificationHistoryProvider.notifier).markAllReadLocally();
    ref.invalidate(unreadNotificationCountProvider);
  }

  Future<void> _handleTap(AppNotification n) async {
    if (!n.isRead) {
      await ref.read(notificationRepositoryProvider).markRead(n.id);
      ref.read(notificationHistoryProvider.notifier).markReadLocally(n.id);
      ref.invalidate(unreadNotificationCountProvider);
    }
    if (n.relatedTable == null || n.relatedId == null || !mounted) return;
    switch (n.relatedTable) {
      case 'vaccinations':
        try {
          final v = await ref.read(vaccinationRepositoryProvider).getById(n.relatedId!);
          if (mounted) context.push('/animals/${v.animalId}');
        } catch (_) {}
        break;
      case 'medicines':
        context.push('/medicines/${n.relatedId}/edit');
        break;
      case 'animal_treatments':
        context.push('/treatments/${n.relatedId}/edit');
        break;
    }
  }

  Future<void> _confirmDelete(AppNotification n) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(AppStrings.deleteNotificationConfirmBody),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(AppStrings.no)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.expenseRed),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(AppStrings.yes),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(notificationRepositoryProvider).delete(n.id);
    ref.read(notificationHistoryProvider.notifier).refresh();
    ref.invalidate(unreadNotificationCountProvider);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(notificationHistoryProvider);

    return Scaffold(
      backgroundColor: AppColors.appBg,
      appBar: AppBar(
        title: Text(AppStrings.notificationsTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.done_all_rounded),
            tooltip: AppStrings.markAllRead,
            onPressed: _markAllRead,
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primaryGreen,
        onRefresh: () => ref.read(notificationHistoryProvider.notifier).refresh(),
        child: _buildBody(s),
      ),
    );
  }

  Widget _buildBody(NotificationHistoryState s) {
    if (s.isLoading && s.items.isEmpty) {
      return ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: 6,
        separatorBuilder: (context, index) => const SizedBox(height: 8),
        itemBuilder: (context, index) => const SkeletonBox(height: 68, borderRadius: 14),
      );
    }
    if (s.error != null && s.items.isEmpty) {
      return ErrorStateView(onRetry: () => ref.read(notificationHistoryProvider.notifier).refresh());
    }
    if (s.items.isEmpty) {
      return ListView(
        controller: _scrollController,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 60),
            child: EmptyStateView(message: AppStrings.noNotifications, icon: Icons.notifications_none_rounded),
          ),
        ],
      );
    }

    return ListView.separated(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      itemCount: s.items.length + (s.hasMore ? 1 : 0),
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        if (index >= s.items.length) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.2, color: AppColors.primaryGreen)),
            ),
          );
        }
        final n = s.items[index];
        return Card(
          color: n.isRead ? AppColors.white : AppColors.lightGreenBg,
          child: ListTile(
            onTap: () => _handleTap(n),
            leading: Icon(
              n.isRead ? Icons.notifications_none_rounded : Icons.notifications_active_rounded,
              color: n.isRead ? AppColors.textSecondary : AppColors.primaryGreen,
            ),
            title: Text(n.titleUrdu ?? '', style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600), textAlign: TextAlign.right),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(n.bodyUrdu ?? '', style: AppTextStyles.caption, textAlign: TextAlign.right),
                const SizedBox(height: 2),
                Text(
                  NotificationDisplay.relativeTime(n.scheduledFor ?? n.createdAt),
                  style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                  textAlign: TextAlign.right,
                ),
              ],
            ),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline, color: AppColors.expenseRed, size: 20),
              onPressed: () => _confirmDelete(n),
            ),
          ),
        );
      },
    );
  }
}
