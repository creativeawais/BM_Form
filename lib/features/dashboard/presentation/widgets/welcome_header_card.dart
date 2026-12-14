import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

class WelcomeHeaderCard extends StatelessWidget {
  const WelcomeHeaderCard({required this.fullName, super.key});

  final String fullName;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final dateLabel = DateFormat('EEEE، d MMMM', 'ur').format(today);

    // Fixed height on purpose -- keeps the photo crop and text block
    // deterministic regardless of screen width, and gives Nastaliq
    // (h2 + body + pill, 3 stacked blocks) plenty of room.
    return SizedBox(
      height: 200,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            // The cow/farm photo already fades to a soft white on its right
            // side, which is where the text sits -- centerLeft keeps the cow
            // in frame if BoxFit.cover has to crop for a narrower screen.
            Positioned.fill(
              child: Image.asset(
                'assets/images/farm_banner.png',
                fit: BoxFit.cover,
                alignment: Alignment.centerLeft,
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: FractionallySizedBox(
                widthFactor: 0.55,
                heightFactor: 1,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 20, 20, 20),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start, // = right edge under RTL
                    children: [
                      Text(
                        '${AppStrings.welcomeGreeting}، $fullName',
                        style: AppTextStyles.h2,
                        textAlign: TextAlign.right,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        AppStrings.todaySummary,
                        style: AppTextStyles.body,
                        textAlign: TextAlign.right,
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(dateLabel, style: AppTextStyles.caption),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
