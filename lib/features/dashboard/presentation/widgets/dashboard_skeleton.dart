import 'package:flutter/material.dart';

import '../../../../core/widgets/skeleton_box.dart';

class DashboardSkeleton extends StatelessWidget {
  const DashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const SkeletonBox(height: 110, borderRadius: 20),
        const SizedBox(height: 16),
        const SkeletonBox(height: 36, borderRadius: 999),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.5,
          children: List.generate(8, (index) => const SkeletonBox(borderRadius: 16, height: 100)),
        ),
        const SizedBox(height: 16),
        const SkeletonBox(height: 220, borderRadius: 16),
        const SizedBox(height: 16),
        const SkeletonBox(height: 100, borderRadius: 16),
      ],
    );
  }
}
