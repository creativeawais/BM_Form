import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/section_heading.dart';
import '../../auth/presentation/providers/auth_providers.dart';

class _SettingsRow {
  const _SettingsRow({required this.icon, required this.label, required this.path});
  final IconData icon;
  final String label;
  final String path;
}

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static const _generalRows = [
    _SettingsRow(icon: Icons.storefront_outlined, label: AppStrings.farmInfo, path: '/settings/farm-info'),
    _SettingsRow(icon: Icons.tune_rounded, label: AppStrings.defaultValues, path: '/settings/default-values'),
    _SettingsRow(icon: Icons.grass_outlined, label: AppStrings.feedRatesTitle, path: '/feed/rates'),
    _SettingsRow(icon: Icons.category_outlined, label: AppStrings.categoriesTitle, path: '/expenses/categories'),
  ];

  static const _accountRows = [
    _SettingsRow(icon: Icons.lock_outline, label: AppStrings.changePassword, path: '/settings/change-password'),
  ];

  static const _aboutRow =
      _SettingsRow(icon: Icons.info_outline, label: AppStrings.aboutApp, path: '/settings/about');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(currentProfileProvider);
    final isAdmin = profileAsync.valueOrNull?.isAdmin ?? false;

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.settings)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionHeading(title: AppStrings.farmInfo, icon: Icons.storefront_outlined),
          const SizedBox(height: 12),
          _RowsCard(rows: _generalRows),
          const SizedBox(height: 24),
          SectionHeading(title: AppStrings.changePassword, icon: Icons.lock_outline),
          const SizedBox(height: 12),
          _RowsCard(rows: _accountRows),
          if (isAdmin) ...[
            const SizedBox(height: 24),
            SectionHeading(title: AppStrings.usersTitle, icon: Icons.group_outlined),
            const SizedBox(height: 12),
            _RowsCard(rows: const [
              _SettingsRow(icon: Icons.group_outlined, label: AppStrings.usersTitle, path: '/users'),
              _SettingsRow(icon: Icons.receipt_long_outlined, label: AppStrings.auditLogTitle, path: '/settings/audit-log'),
            ]),
          ],
          const SizedBox(height: 24),
          SectionHeading(title: AppStrings.aboutApp, icon: Icons.info_outline),
          const SizedBox(height: 12),
          _RowsCard(rows: const [_aboutRow]),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _RowsCard extends StatelessWidget {
  const _RowsCard({required this.rows});
  final List<_SettingsRow> rows;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            ListTile(
              leading: Icon(rows[i].icon, color: AppColors.primaryGreen),
              title: Text(rows[i].label, style: AppTextStyles.body, textAlign: TextAlign.right),
              trailing: const Icon(Icons.chevron_left_rounded, color: AppColors.textSecondary),
              onTap: () => context.push(rows[i].path),
            ),
            if (i != rows.length - 1) const Divider(height: 1),
          ],
        ],
      ),
    );
  }
}
