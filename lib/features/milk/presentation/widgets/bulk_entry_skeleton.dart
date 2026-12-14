import 'package:flutter/material.dart';

import '../../../../core/widgets/skeleton_box.dart';

class BulkEntrySkeleton extends StatelessWidget {
  const BulkEntrySkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: 8,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) => const SkeletonBox(height: 76, borderRadius: 16),
    );
  }
}
