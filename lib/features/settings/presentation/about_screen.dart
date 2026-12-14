import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.appBg,
      appBar: AppBar(title: const Text(AppStrings.aboutApp)),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 12),
          Center(
            child: Container(
              width: 84,
              height: 84,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: AppColors.lightGreenBg, borderRadius: BorderRadius.circular(22)),
              child: const Icon(Icons.agriculture_outlined, color: AppColors.primaryGreen, size: 44),
            ),
          ),
          const SizedBox(height: 16),
          Text(AppStrings.appName, style: AppTextStyles.h2, textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text(AppStrings.appVersionLabel, style: AppTextStyles.caption, textAlign: TextAlign.center),
          const SizedBox(height: 20),
          Text(
            AppStrings.appDescription,
            style: AppTextStyles.body,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
