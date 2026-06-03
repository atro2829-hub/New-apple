// ============================================
// Apple.NET - SIM Cards Coming Soon Page
// Decorative placeholder with "قريباً" message
// ============================================

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../widgets/app_logo.dart';

class SimsPage extends StatelessWidget {
  const SimsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xxxl,
          vertical: AppSpacing.xxxl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Decorative satellite dish icon
            Stack(
              alignment: Alignment.center,
              children: [
                // Outer glow
                Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.lightGreen.withValues(alpha: 0.4),
                  ),
                ),
                // Inner circle
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.lightGreen,
                  ),
                  child: const Icon(
                    Icons.satellite_alt,
                    size: 48,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppSpacing.xxxl),

            // App icon
            const AppleNetLogo(size: 40, showText: false),

            const SizedBox(height: AppSpacing.xxl),

            // Title
            const Text(
              'شرائح SIM',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w900,
                color: AppColors.textPrimary,
                fontFamily: 'NotoSansArabic',
              ),
            ),

            const SizedBox(height: AppSpacing.md),

            // Coming soon badge
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.sm + 2,
              ),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, AppColors.secondaryGreen],
                ),
                borderRadius: BorderRadius.circular(AppRadius.full),
              ),
              child: const Text(
                'قريباً',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
            ),

            const SizedBox(height: AppSpacing.xl),

            // Subtitle
            const Text(
              'قريباً ستتوفر شرائح SIM',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                color: AppColors.textSecondary,
                fontFamily: 'NotoSansArabic',
                height: 1.6,
              ),
            ),

            const SizedBox(height: AppSpacing.sm),

            const Text(
              'ترقبوا إطلاق خدمة شرائح الاتصال قريباً',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textMuted,
                fontFamily: 'NotoSansArabic',
                height: 1.5,
              ),
            ),

            const SizedBox(height: AppSpacing.xxxl),

            // Decorative signal bars
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(5, (i) {
                final height = 12.0 + (i * 8.0);
                return Container(
                  width: 8,
                  height: height,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: AppColors.primary
                        .withValues(alpha: 0.3 + (i * 0.15)),
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}
