// ============================================
// Apple.NET - Empty State Widget
// Centered layout with icon, title, subtitle
// Optional action button
// ============================================

import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'green_button.dart';

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionText;
  final VoidCallback? onAction;

  const EmptyState({
    super.key,
    this.icon = Icons.inbox,
    required this.title,
    required this.subtitle,
    this.actionText,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xxl,
          vertical: AppSpacing.xxxl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.lightGreen,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 32,
                color: AppColors.primary,
              ),
            ),

            const SizedBox(height: AppSpacing.xl),

            // Title
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                fontFamily: 'NotoSansArabic',
              ),
            ),

            const SizedBox(height: AppSpacing.sm),

            // Subtitle
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                fontFamily: 'NotoSansArabic',
                height: 1.5,
              ),
            ),

            // Optional action button
            if (actionText != null && onAction != null) ...[
              const SizedBox(height: AppSpacing.xxl),
              GreenButton(
                text: actionText!,
                onTap: onAction,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
