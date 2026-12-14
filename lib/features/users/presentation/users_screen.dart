import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../auth/presentation/providers/auth_providers.dart';
import '../domain/farm_user.dart';
import 'providers/user_providers.dart';
import 'widgets/add_user_dialog.dart';
import 'widgets/edit_user_dialog.dart';
import 'widgets/view_password_dialog.dart';

class UsersScreen extends ConsumerWidget {
  const UsersScreen({super.key});

  String _roleLabel(String role) {
    switch (role) {
      case 'admin':
        return AppStrings.roleAdmin;
      case 'manager':
        return AppStrings.roleManager;
      default:
        return AppStrings.roleWorker;
    }
  }

  Future<void> _confirmToggleActive(
    BuildContext context,
    WidgetRef ref,
    FarmUser user,
  ) async {
    final goingInactive = user.isActive;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          goingInactive ? AppStrings.deactivateUser : AppStrings.activateUser,
        ),
        content: Text(
          goingInactive
              ? AppStrings.deactivateConfirm
              : AppStrings.activateConfirm,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(AppStrings.no),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: goingInactive
                  ? AppColors.expenseRed
                  : AppColors.primaryGreen,
            ),
            child: Text(AppStrings.yes),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await ref.read(userRepositoryProvider).setActive(user.id, !user.isActive);
    ref.invalidate(farmUsersProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(currentProfileProvider);

    return Scaffold(
      backgroundColor: AppColors.appBg,
      appBar: AppBar(title: Text(AppStrings.usersTitle)),
      body: profileAsync.when(
        data: (profile) {
          if (profile == null || !profile.isAdmin) {
            return Center(
              child: Text(AppStrings.accessDenied, style: AppTextStyles.body),
            );
          }
          return _UsersList(
            onEdit: (user) => showDialog<bool>(
              context: context,
              builder: (context) => EditUserDialog(user: user),
            ),
            onViewPassword: (user) => showDialog<void>(
              context: context,
              builder: (context) =>
                  ViewPasswordDialog(userId: user.id, fullName: user.fullName),
            ),
            onToggleActive: (user) => _confirmToggleActive(context, ref, user),
            roleLabel: _roleLabel,
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primaryGreen),
        ),
        error: (_, _) => Center(
          child: Text(AppStrings.genericError, style: AppTextStyles.body),
        ),
      ),
      floatingActionButton: profileAsync.valueOrNull?.isAdmin == true
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.primaryGreen,
              foregroundColor: AppColors.white,
              onPressed: () {
                showDialog<bool>(
                  context: context,
                  builder: (context) => const AddUserDialog(),
                );
              },
              icon: const Icon(Icons.person_add_alt_1),
              label: Text(AppStrings.addUser),
            )
          : null,
    );
  }
}

class _UsersList extends ConsumerWidget {
  const _UsersList({
    required this.onEdit,
    required this.onViewPassword,
    required this.onToggleActive,
    required this.roleLabel,
  });

  final void Function(FarmUser user) onEdit;
  final void Function(FarmUser user) onViewPassword;
  final void Function(FarmUser user) onToggleActive;
  final String Function(String role) roleLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usersAsync = ref.watch(farmUsersProvider);

    return usersAsync.when(
      data: (users) {
        if (users.isEmpty) {
          return Center(
            child: Text(AppStrings.noUsersFound, style: AppTextStyles.body),
          );
        }
        return RefreshIndicator(
          color: AppColors.primaryGreen,
          onRefresh: () async => ref.invalidate(farmUsersProvider),
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            itemCount: users.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final user = users[index];
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Row(
                        children: [
                          _StatusBadge(isActive: user.isActive),
                          const Spacer(),
                          Text(user.fullName, style: AppTextStyles.title),
                        ],
                      ),
                      if (user.email != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          user.email!,
                          textDirection: TextDirection.ltr,
                          style: AppTextStyles.caption,
                        ),
                      ],
                      const SizedBox(height: 6),
                      Text(roleLabel(user.role), style: AppTextStyles.body),
                      const SizedBox(height: 8),
                      const Divider(height: 1),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          IconButton(
                            tooltip: AppStrings.viewPassword,
                            icon: const Icon(
                              Icons.key_outlined,
                              color: AppColors.warningOrange,
                            ),
                            onPressed: () => onViewPassword(user),
                          ),
                          IconButton(
                            tooltip: AppStrings.editUser,
                            icon: const Icon(
                              Icons.edit_outlined,
                              color: AppColors.milkBlue,
                            ),
                            onPressed: () => onEdit(user),
                          ),
                          IconButton(
                            tooltip: user.isActive
                                ? AppStrings.deactivateUser
                                : AppStrings.activateUser,
                            icon: Icon(
                              user.isActive
                                  ? Icons.block_outlined
                                  : Icons.check_circle_outline,
                              color: user.isActive
                                  ? AppColors.expenseRed
                                  : AppColors.primaryGreen,
                            ),
                            onPressed: () => onToggleActive(user),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
      loading: () => const Center(
        child: CircularProgressIndicator(color: AppColors.primaryGreen),
      ),
      error: (_, _) => Center(
        child: Text(AppStrings.genericError, style: AppTextStyles.body),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.isActive});

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final color = isActive ? AppColors.primaryGreen : AppColors.expenseRed;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        isActive ? AppStrings.active : AppStrings.inactive,
        style: AppTextStyles.caption.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
