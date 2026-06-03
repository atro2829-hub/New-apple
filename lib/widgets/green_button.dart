// ============================================
// Apple.NET - Primary Green Gradient Button
// Gradient from #1B7A3D → #22A24D (RTL-aware)
// Supports loading state, optional icon
// ============================================

import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class GreenButton extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  final bool isLoading;
  final IconData? icon;
  final bool enabled;
  final double? width;

  const GreenButton({
    super.key,
    required this.text,
    this.onTap,
    this.isLoading = false,
    this.icon,
    this.enabled = true,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    final isRTL = Directionality.of(context) == TextDirection.rtl;
    final isDisabled = !enabled || isLoading;

    return SizedBox(
      width: width ?? double.infinity,
      height: 52,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDisabled
                ? [AppColors.primary.withValues(alpha: 0.5), AppColors.secondaryGreen.withValues(alpha: 0.5)]
                : [AppColors.primary, AppColors.secondaryGreen],
            // RTL: gradient flows right → left; LTR: left → right
            begin: isRTL ? Alignment.centerRight : Alignment.centerLeft,
            end: isRTL ? Alignment.centerLeft : Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(AppRadius.xxl),
          boxShadow: isDisabled
              ? null
              : [
                  BoxShadow(
                    color: AppColors.greenShadow,
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: isDisabled ? null : onTap,
            borderRadius: BorderRadius.circular(AppRadius.xxl),
            child: Center(
              child: _buildChild(isRTL),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChild(bool isRTL) {
    if (isLoading) {
      return SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
        ),
      );
    }

    if (icon != null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: isRTL
            ? [
                Text(
                  text,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
                const SizedBox(width: 8),
                Icon(icon, size: 18, color: Colors.white),
              ]
            : [
                Icon(icon, size: 18, color: Colors.white),
                const SizedBox(width: 8),
                Text(
                  text,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              ],
      );
    }

    return Text(
      text,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 15,
        fontWeight: FontWeight.w700,
        fontFamily: 'NotoSansArabic',
      ),
    );
  }
}
