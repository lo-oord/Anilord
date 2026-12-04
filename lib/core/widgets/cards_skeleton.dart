import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';

import 'package:anilord/core/theme/app_tokens.dart';
import 'package:anilord/core/widgets/app_network_image.dart';

/// Skeleton rows mirroring the real list card, so first loads keep the layout.
class CardsSkeleton extends StatelessWidget {
  const CardsSkeleton({this.count = 6, super.key});

  final int count;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Skeletonizer(
      ignorePointers: true,
      child: Column(
        children: [
          for (int index = 0; index < count; index++)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  const SurfaceBlock(width: 92, height: 138),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _Line(color: scheme.surfaceContainerHighest),
                        const SizedBox(height: AppSpacing.xs),
                        SizedBox(
                          width: 140,
                          child: _Line(
                            color: scheme.surfaceContainerHighest,
                            height: 10,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        SizedBox(
                          width: 76,
                          child: _Line(
                            color: scheme.surfaceContainerHighest,
                            height: 16,
                            radius: AppRadii.pill,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({
    required this.color,
    this.height = 14,
    this.radius = AppSpacing.xxs,
  });

  final Color color;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}
