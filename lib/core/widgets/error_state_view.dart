import 'package:flutter/material.dart';

import '../constants/app_strings.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

// Never show a raw Supabase/Postgrest error -- always this instead.
class ErrorStateView extends StatelessWidget {
  const ErrorStateView({required this.onRetry, this.message, super.key});

  final VoidCallback onRetry;
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded, color: AppColors.expenseRed, size: 40),
            const SizedBox(height: 12),
            Text(
              message ?? AppStrings.genericError,
              style: AppTextStyles.body,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryGreen),
              icon: const Icon(Icons.refresh_rounded, color: AppColors.white),
              label: Text(AppStrings.retry),
            ),
          ],
        ),
      ),
    );
  }
}
