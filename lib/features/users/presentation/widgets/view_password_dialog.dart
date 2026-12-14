import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/user_providers.dart';

class ViewPasswordDialog extends ConsumerWidget {
  const ViewPasswordDialog({required this.userId, required this.fullName, super.key});

  final String userId;
  final String fullName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final passwordFuture = ref.watch(userRepositoryProvider).fetchPassword(userId);

    return AlertDialog(
      title: Text(AppStrings.viewPassword),
      content: FutureBuilder<String?>(
        future: passwordFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const SizedBox(
              height: 60,
              child: Center(child: CircularProgressIndicator(color: AppColors.primaryGreen)),
            );
          }
          final password = snapshot.data;
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(fullName, style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.lightGreenBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: SelectableText(
                  password ?? '-',
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMain,
                  ),
                ),
              ),
            ],
          );
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(AppStrings.cancel),
        ),
      ],
    );
  }
}
