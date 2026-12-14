import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

// Small icon + title + a divider trailing off to fill the remaining width.
class SectionHeading extends StatelessWidget {
  const SectionHeading({
    required this.title,
    this.icon = Icons.bolt_rounded,
    super.key,
  });

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primaryGreen, size: 18),
        const SizedBox(width: 6),
        Text(title, style: AppTextStyles.title),
        const SizedBox(width: 10),
        const Expanded(child: Divider(color: AppColors.border)),
      ],
    );
  }
}
