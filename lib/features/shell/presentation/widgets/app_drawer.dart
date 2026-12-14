import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../auth/presentation/providers/auth_providers.dart';

class _DrawerItem {
  const _DrawerItem({required this.icon, required this.label, required this.path});
  final IconData icon;
  final String label;
  final String path;
}

class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  // These are the bottom-nav shell's own branches (StatefulShellRoute) --
  // switching to one of them is a tab change (context.go). Every other
  // drawer item is a regular pushed route sitting on top of the shell (same
  // as /users), so the back button returns to wherever the drawer was opened
  // from instead of replacing the whole navigation stack.
  static const _shellBranchPaths = {'/dashboard', '/animals', '/milk', '/sales', '/reports'};

  static final _items = [
    const _DrawerItem(icon: Icons.dashboard_outlined, label: AppStrings.dashboard, path: '/dashboard'),
    const _DrawerItem(icon: Icons.pets_outlined, label: AppStrings.animals, path: '/animals'),
    const _DrawerItem(icon: Icons.water_drop_outlined, label: AppStrings.milkRecord, path: '/milk'),
    const _DrawerItem(icon: Icons.point_of_sale_outlined, label: AppStrings.milkSales, path: '/sales'),
    const _DrawerItem(icon: Icons.people_alt_outlined, label: AppStrings.customers, path: '/customers'),
    const _DrawerItem(icon: Icons.local_shipping_outlined, label: AppStrings.suppliersTitle, path: '/suppliers'),
    const _DrawerItem(icon: Icons.receipt_long_outlined, label: AppStrings.expenses, path: '/expenses'),
    const _DrawerItem(icon: Icons.engineering_outlined, label: AppStrings.workersTitle, path: '/workers'),
    const _DrawerItem(icon: Icons.grass_outlined, label: AppStrings.fodderAndFeed, path: '/feed'),
    const _DrawerItem(icon: Icons.medication_outlined, label: AppStrings.medicines, path: '/medicines'),
    const _DrawerItem(icon: Icons.healing_outlined, label: AppStrings.treatment, path: '/treatments'),
    const _DrawerItem(icon: Icons.vaccines_outlined, label: AppStrings.vaccination, path: '/vaccinations'),
    const _DrawerItem(icon: Icons.bar_chart_outlined, label: AppStrings.reports, path: '/reports'),
    const _DrawerItem(icon: Icons.account_balance_outlined, label: AppStrings.profitAndLoss, path: '/reports/profit-loss'),
  ];

  static const _settingsItem = _DrawerItem(
    icon: Icons.settings_outlined,
    label: AppStrings.settings,
    path: '/settings',
  );

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppStrings.logout),
        content: Text(AppStrings.logoutConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(AppStrings.no),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.expenseRed),
            child: Text(AppStrings.yes),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      // Close the drawer only now -- popping it before showDialog (the old
      // order) reused a context that was already being torn down, so the
      // dialog never reliably appeared and signOut() was never reached.
      if (context.mounted) Navigator.of(context).pop();
      await ref.read(authRepositoryProvider).signOut();
    }
  }

  String _roleLabel(String? role) {
    switch (role) {
      case 'admin':
        return AppStrings.roleAdmin;
      case 'manager':
        return AppStrings.roleManager;
      default:
        return AppStrings.roleWorker;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(currentProfileProvider);
    final profile = profileAsync.valueOrNull;
    final currentPath = GoRouterState.of(context).matchedLocation;

    return Drawer(
      backgroundColor: AppColors.appBg,
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
              color: AppColors.lightGreenBg,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const CircleAvatar(
                    radius: 26,
                    backgroundColor: AppColors.white,
                    child: Icon(Icons.person, color: AppColors.primaryGreen, size: 28),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    profile?.fullName ?? '-',
                    style: AppTextStyles.title,
                    textAlign: TextAlign.right,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _roleLabel(profile?.role),
                    style: AppTextStyles.caption,
                    textAlign: TextAlign.right,
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  for (final item in _items)
                    ListTile(
                      leading: Icon(item.icon, color: AppColors.textSecondary),
                      title: Text(item.label, style: AppTextStyles.body),
                      selected: currentPath == item.path,
                      selectedTileColor: AppColors.lightGreenBg,
                      onTap: () {
                        Navigator.of(context).pop();
                        if (_shellBranchPaths.contains(item.path)) {
                          context.go(item.path);
                        } else {
                          context.push(item.path);
                        }
                      },
                    ),
                  if (profile?.isAdmin == true)
                    ListTile(
                      leading: const Icon(Icons.group_outlined, color: AppColors.textSecondary),
                      title: Text(AppStrings.usersTitle, style: AppTextStyles.body),
                      onTap: () {
                        Navigator.of(context).pop();
                        context.push('/users');
                      },
                    ),
                  ListTile(
                    leading: Icon(_settingsItem.icon, color: AppColors.textSecondary),
                    title: Text(_settingsItem.label, style: AppTextStyles.body),
                    onTap: () {
                      Navigator.of(context).pop();
                      context.push(_settingsItem.path);
                    },
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.logout_rounded, color: AppColors.expenseRed),
                    title: Text(
                      AppStrings.logout,
                      style: AppTextStyles.body.copyWith(color: AppColors.expenseRed),
                    ),
                    onTap: () => _confirmLogout(context, ref),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
