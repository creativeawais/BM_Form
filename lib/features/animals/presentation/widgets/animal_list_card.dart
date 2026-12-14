import 'package:flutter/material.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/app_number_format.dart';
import '../../domain/animal.dart';
import '../animal_status_display.dart';
import 'animal_avatar.dart';
import 'status_badge.dart';

class AnimalListCard extends StatelessWidget {
  const AnimalListCard({required this.animal, required this.onTap, super.key});

  final Animal animal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              AnimalAvatar(imagePath: animal.imagePath, updatedAt: animal.updatedAt, size: 56),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start, // = right edge under RTL
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      animal.displayName,
                      style: AppTextStyles.title,
                      textAlign: TextAlign.right,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      [animal.tagNumber, if (animal.breed != null) animal.breed!].join(' • '),
                      style: AppTextStyles.caption,
                      textAlign: TextAlign.right,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        StatusBadge(
                          label: AnimalStatusDisplay.statusLabel(animal.status),
                          color: AnimalStatusDisplay.statusColor(animal.status),
                        ),
                        Text(
                          '${AppNumberFormat.quantity(animal.avgDailyMilk)} ${AppStrings.litresPerDay}',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.milkBlue,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
