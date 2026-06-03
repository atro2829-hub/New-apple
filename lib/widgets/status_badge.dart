// ============================================
// Apple.NET - Status Badge
// Small colored pill with text
// Colors by status: pending (amber), approved/success (green),
//   rejected/error (red), info (blue)
// ============================================

import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

enum BadgeStatus {
  pending,
  approved,
  success,
  rejected,
  error,
  info,
}

class StatusBadge extends StatelessWidget {
  final String text;
  final BadgeStatus status;
  final double fontSize;

  const StatusBadge({
    super.key,
    required this.text,
    required this.status,
    this.fontSize = 11,
  });

  @override
  Widget build(BuildContext context) {
    final colors = _statusColors();

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs + 1,
      ),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(
          color: colors.border,
          width: 1,
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          fontFamily: 'NotoSansArabic',
          color: colors.text,
        ),
      ),
    );
  }

  _BadgeColorSet _statusColors() {
    switch (status) {
      case BadgeStatus.pending:
        return _BadgeColorSet(
          background: const Color(0xFFFFF8E1), // amber-50
          border: const Color(0x33F59E0B),     // amber with 20% opacity
          text: const Color(0xFFB45309),        // amber-700
        );
      case BadgeStatus.approved:
      case BadgeStatus.success:
        return _BadgeColorSet(
          background: AppColors.lightGreen,
          border: const Color(0x3322C55E),      // green with 20% opacity
          text: AppColors.primary,
        );
      case BadgeStatus.rejected:
      case BadgeStatus.error:
        return _BadgeColorSet(
          background: const Color(0xFFFEF2F2), // red-50
          border: const Color(0x33EF4444),      // red with 20% opacity
          text: const Color(0xFFB91C1C),        // red-700
        );
      case BadgeStatus.info:
        return _BadgeColorSet(
          background: const Color(0xFFEFF6FF), // blue-50
          border: const Color(0x333B82F6),      // blue with 20% opacity
          text: const Color(0xFF1D4ED8),        // blue-700
        );
    }
  }
}

class _BadgeColorSet {
  final Color background;
  final Color border;
  final Color text;

  const _BadgeColorSet({
    required this.background,
    required this.border,
    required this.text,
  });
}
