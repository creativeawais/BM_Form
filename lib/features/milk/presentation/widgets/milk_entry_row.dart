import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/app_number_format.dart';
import '../../../animals/domain/animal.dart';
import '../../../animals/presentation/widgets/animal_avatar.dart';

class MilkEntryRow extends StatelessWidget {
  const MilkEntryRow({
    required this.animal,
    required this.morningController,
    required this.eveningController,
    required this.afternoonController,
    required this.showAfternoon,
    required this.rowTotal,
    required this.yesterdayTotal,
    required this.onChanged,
    super.key,
  });

  final Animal animal;
  final TextEditingController morningController;
  final TextEditingController eveningController;
  final TextEditingController afternoonController;
  final bool showAfternoon;
  final double rowTotal;
  final double? yesterdayTotal;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            AnimalAvatar(imagePath: animal.imagePath, updatedAt: animal.updatedAt, size: 44),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, // = right edge under RTL
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    animal.displayName,
                    style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    animal.tagNumber,
                    style: AppTextStyles.caption,
                    textAlign: TextAlign.right,
                  ),
                  if (yesterdayTotal != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        '${AppStrings.yesterday}: ${AppNumberFormat.quantity(yesterdayTotal!)}',
                        style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                        textAlign: TextAlign.right,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            MilkQtyField(label: AppStrings.morning, controller: morningController, onChanged: onChanged),
            const SizedBox(width: 6),
            MilkQtyField(label: AppStrings.evening, controller: eveningController, onChanged: onChanged),
            if (showAfternoon) ...[
              const SizedBox(width: 6),
              MilkQtyField(
                label: AppStrings.afternoon,
                controller: afternoonController,
                onChanged: onChanged,
              ),
            ],
            const SizedBox(width: 8),
            SizedBox(
              width: 44,
              child: Text(
                AppNumberFormat.quantity(rowTotal),
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.center,
                style: AppTextStyles.body.copyWith(
                  fontWeight: FontWeight.w800,
                  color: rowTotal > 0 ? AppColors.primaryGreen : AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Public: also reused by CollectiveMilkEntryCard for the whole-herd shortcut.
class MilkQtyField extends StatelessWidget {
  const MilkQtyField({required this.label, required this.controller, required this.onChanged, super.key});

  final String label;
  final TextEditingController controller;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 56,
      child: TextField(
        controller: controller,
        onChanged: (_) => onChanged(),
        textAlign: TextAlign.center,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textInputAction: TextInputAction.next,
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'^\d{0,3}(\.\d{0,2})?')),
        ],
        style: AppTextStyles.body,
        decoration: InputDecoration(
          isDense: true,
          labelText: label,
          labelStyle: AppTextStyles.caption,
          contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: AppColors.border),
          ),
        ),
      ),
    );
  }
}
