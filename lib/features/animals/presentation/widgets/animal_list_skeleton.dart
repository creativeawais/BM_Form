import 'package:flutter/material.dart';

import '../../../../core/widgets/skeleton_box.dart';

class AnimalListSkeleton extends StatelessWidget {
  const AnimalListSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: 6,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) => const SkeletonBox(height: 92, borderRadius: 16),
    );
  }
}
