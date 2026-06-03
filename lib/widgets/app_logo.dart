import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Apple Net logo widget used throughout the app.
///
/// Renders a stylized apple icon with the "Apple Net" text.
/// Can be customized with [size], [color], and [showText].
class AppleNetLogo extends StatelessWidget {
  const AppleNetLogo({
    super.key,
    this.size = 48,
    this.color = AppColors.primary,
    this.showText = true,
    this.textStyle,
  });

  final double size;
  final Color color;
  final bool showText;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Apple icon
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.secondaryGreen, AppColors.primary],
            ),
            borderRadius: BorderRadius.circular(size * 0.25),
            boxShadow: [
              BoxShadow(
                color: AppColors.greenShadow,
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Center(
            child: Icon(
              Icons.apple_rounded,
              size: size * 0.6,
              color: Colors.white,
            ),
          ),
        ),
        if (showText) ...[
          const SizedBox(height: 8),
          Text(
            'Apple Net',
            style: textStyle ??
                TextStyle(
                  fontSize: size * 0.35,
                  fontWeight: FontWeight.w900,
                  color: color,
                  letterSpacing: -0.5,
                  fontFamily: 'NotoSansArabic',
                ),
          ),
        ],
      ],
    );
  }
}
