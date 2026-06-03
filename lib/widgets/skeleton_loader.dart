// ============================================
// Apple.NET - Shimmer Loading Skeleton
// Green-tinted shimmer animation
// Shapes: line, circle, card, rectangle
// Configurable width / height
// ============================================

import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../theme/app_colors.dart';

enum SkeletonShape { line, circle, card, rectangle }

class SkeletonLoader extends StatelessWidget {
  final SkeletonShape shape;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  /// Fractional width factor (0.0–1.0). When non-null, takes precedence
  /// over [width] and renders inside a FractionallySizedBox.
  final double? widthFactor;

  const SkeletonLoader({
    super.key,
    this.shape = SkeletonShape.line,
    this.width,
    this.height,
    this.borderRadius,
    this.widthFactor,
  });

  // ---- Convenience constructors ----

  /// Single horizontal line (default height 14).
  /// Set [widthFactor] for a percentage of the parent width (e.g. 0.6 = 60%).
  const SkeletonLoader.line({
    super.key,
    this.width,
    this.height = 14,
    this.widthFactor,
  })  : shape = SkeletonShape.line,
        borderRadius = null;

  /// Circular skeleton (uses width as diameter)
  const SkeletonLoader.circle({
    super.key,
    double size = 48,
  })  : shape = SkeletonShape.circle,
        width = size,
        height = size,
        borderRadius = null,
        widthFactor = null;

  /// Card-shaped skeleton with rounded corners
  const SkeletonLoader.card({
    super.key,
    this.width,
    this.height = 120,
  })  : shape = SkeletonShape.card,
        borderRadius = null,
        widthFactor = null;

  /// Generic rectangle skeleton
  const SkeletonLoader.rectangle({
    super.key,
    this.width,
    this.height = 80,
    this.borderRadius,
    this.widthFactor,
  }) : shape = SkeletonShape.rectangle;

  @override
  Widget build(BuildContext context) {
    final effectiveBorderRadius = _effectiveBorderRadius();
    final container = Container(
      width: widthFactor != null ? null : (width ?? double.infinity),
      height: _effectiveHeight(),
      decoration: BoxDecoration(
        color: AppColors.lightGreen,
        borderRadius: shape == SkeletonShape.circle
            ? null
            : effectiveBorderRadius,
        shape: shape == SkeletonShape.circle
            ? BoxShape.circle
            : BoxShape.rectangle,
      ),
    );

    final shimmer = Shimmer.fromColors(
      baseColor: AppColors.lightGreen,
      highlightColor: Colors.white,
      period: const Duration(milliseconds: 1200),
      child: widthFactor != null
          ? FractionallySizedBox(
              widthFactor: widthFactor!,
              child: container,
            )
          : container,
    );

    return shimmer;
  }

  double _effectiveHeight() {
    if (height != null) return height!;
    switch (shape) {
      case SkeletonShape.line:
        return 14;
      case SkeletonShape.circle:
        return width ?? 48;
      case SkeletonShape.card:
        return 120;
      case SkeletonShape.rectangle:
        return 80;
    }
  }

  BorderRadius _effectiveBorderRadius() {
    if (borderRadius != null) return borderRadius!;
    switch (shape) {
      case SkeletonShape.line:
        return BorderRadius.circular(AppRadius.sm);
      case SkeletonShape.circle:
        return BorderRadius.zero; // unused for circle
      case SkeletonShape.card:
        return BorderRadius.circular(AppRadius.xl);
      case SkeletonShape.rectangle:
        return BorderRadius.circular(AppRadius.md);
    }
  }
}

// ============================================
// Compound skeleton layouts for common patterns
// ============================================

/// A pre-built skeleton that mimics a list item with circle + two lines.
class SkeletonListItem extends StatelessWidget {
  const SkeletonListItem({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          SkeletonLoader.circle(size: 44),
          SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonLoader.line(widthFactor: 0.6, height: 14),
                SizedBox(height: AppSpacing.sm),
                SkeletonLoader.line(widthFactor: 0.4, height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A pre-built skeleton that mimics a balance card.
class SkeletonBalanceCard extends StatelessWidget {
  const SkeletonBalanceCard({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonLoader.line(widthFactor: 0.3, height: 12),
          SizedBox(height: AppSpacing.sm),
          SkeletonLoader.line(widthFactor: 0.5, height: 16),
          SizedBox(height: AppSpacing.xl),
          SkeletonLoader.line(widthFactor: 0.25, height: 10),
          SizedBox(height: AppSpacing.xs),
          SkeletonLoader.line(widthFactor: 0.6, height: 24),
        ],
      ),
    );
  }
}
