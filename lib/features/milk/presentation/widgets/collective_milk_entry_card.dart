import 'package:flutter/material.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/app_number_format.dart';
import 'milk_entry_row.dart' show MilkQtyField;

// Whole-herd shortcut. Deliberately its own two-row layout (label+total on
// top, fields below) rather than MilkEntryRow's single Row -- cramming an
// icon, a two-line label, and up to 3 qty fields into one Row left almost no
// width for the label once the afternoon field appeared, and the label text
// wrapped one letter per line. Stacking removes the squeeze entirely,
// regardless of how many time-slot fields are shown.
class CollectiveMilkEntryCard extends StatelessWidget {
  const CollectiveMilkEntryCard({
    required this.morningController,
    required this.eveningController,
    required this.afternoonController,
    required this.showAfternoon,
    required this.rowTotal,
    required this.onChanged,
    super.key,
  });

  final TextEditingController morningController;
  final TextEditingController eveningController;
  final TextEditingController afternoonController;
  final bool showAfternoon;
  final double rowTotal;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.lightGreenBg,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(color: AppColors.white, shape: BoxShape.circle),
                  child: const Icon(Icons.groups_outlined, color: AppColors.primaryDarkGreen, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start, // = right edge under RTL
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        AppStrings.collectiveMilkEntry,
                        style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700),
                        textAlign: TextAlign.right,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        AppStrings.collectiveMilkEntryHint,
                        style: AppTextStyles.caption,
                        textAlign: TextAlign.right,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  AppNumberFormat.quantity(rowTotal),
                  textDirection: TextDirection.ltr,
                  style: AppTextStyles.title.copyWith(
                    fontWeight: FontWeight.w800,
                    color: rowTotal > 0 ? AppColors.primaryGreen : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                MilkQtyField(label: AppStrings.morning, controller: morningController, onChanged: onChanged),
                MilkQtyField(label: AppStrings.evening, controller: eveningController, onChanged: onChanged),
                if (showAfternoon)
                  MilkQtyField(
                    label: AppStrings.afternoon,
                    controller: afternoonController,
                    onChanged: onChanged,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
