import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../providers/animal_providers.dart';

// Single place that turns an animal's image_path into a cached, cropped
// circle -- used by the list card, profile header, and form picker so the
// URL-resolution + placeholder/error handling never drifts between them.
class AnimalAvatar extends ConsumerWidget {
  const AnimalAvatar({
    required this.imagePath,
    required this.updatedAt,
    this.size = 56,
    super.key,
  });

  final String? imagePath;
  final DateTime? updatedAt;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = ref.watch(animalImageServiceProvider).urlFor(imagePath, version: updatedAt);

    return ClipRRect(
      borderRadius: BorderRadius.circular(size),
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        color: AppColors.lightGreenBg,
        child: url == null
            ? _Placeholder(size: size)
            : CachedNetworkImage(
                imageUrl: url,
                width: size,
                height: size,
                fit: BoxFit.cover,
                placeholder: (context, url) => _Placeholder(size: size),
                errorWidget: (context, url, error) => _Placeholder(size: size),
              ),
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Icon(Icons.pets_rounded, color: AppColors.primaryGreen, size: size * 0.5);
  }
}
