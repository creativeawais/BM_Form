import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../notifications/presentation/providers/notification_providers.dart';
import 'widgets/app_drawer.dart';

class AppShell extends ConsumerWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  static const _tabs = [
    (icon: Icons.dashboard_outlined, activeIcon: Icons.dashboard_rounded, label: AppStrings.dashboard),
    (icon: Icons.pets_outlined, activeIcon: Icons.pets_rounded, label: AppStrings.animals),
    (icon: Icons.water_drop_outlined, activeIcon: Icons.water_drop_rounded, label: AppStrings.milk),
    (icon: Icons.point_of_sale_outlined, activeIcon: Icons.point_of_sale_rounded, label: AppStrings.sales),
    (icon: Icons.bar_chart_outlined, activeIcon: Icons.bar_chart_rounded, label: AppStrings.reports),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unreadCount = ref.watch(unreadNotificationCountProvider).valueOrNull ?? 0;
    return Scaffold(
      backgroundColor: AppColors.appBg,
      appBar: AppBar(
        titleSpacing: 0,
        // The app bar title is the one spot besides the login screen that
        // stays English/Latin -- everything else in the shell is Urdu.
        title: const Directionality(
          textDirection: TextDirection.ltr,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                'BMD FARM',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMain,
                ),
              ),
              Text(
                'Bismillah Dairy Farm',
                style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            icon: Badge(
              isLabelVisible: unreadCount > 0,
              label: Text(unreadCount > 99 ? '99+' : '$unreadCount'),
              backgroundColor: AppColors.expenseRed,
              child: const Icon(Icons.notifications_none_rounded),
            ),
            tooltip: AppStrings.notificationsTitle,
            onPressed: () => context.push('/notifications'),
          ),
          const Padding(
            padding: EdgeInsets.only(left: 12, right: 4),
            child: CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.lightGreenBg,
              child: Icon(Icons.person, color: AppColors.primaryGreen),
            ),
          ),
        ],
      ),
      drawer: const AppDrawer(),
      body: navigationShell,
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return AppTextStyles.caption.copyWith(
              color: selected ? AppColors.primaryGreen : AppColors.textSecondary,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
            );
          }),
        ),
        child: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: (index) {
            navigationShell.goBranch(
              index,
              initialLocation: index == navigationShell.currentIndex,
            );
          },
          backgroundColor: AppColors.white,
          indicatorColor: AppColors.lightGreenBg,
          destinations: [
            for (final tab in _tabs)
              NavigationDestination(
                icon: Icon(tab.icon, color: AppColors.textSecondary),
                selectedIcon: Icon(tab.activeIcon, color: AppColors.primaryGreen),
                label: tab.label,
              ),
          ],
        ),
      ),
    );
  }
}
