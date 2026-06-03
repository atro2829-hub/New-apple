// ============================================
// Apple.NET - Dots Logo Widget
// 4 colored dots (red, blue, yellow, green)
// arranged horizontally with "AppleNet" text
// Supports sm / md / lg sizes and staggered animation
// ============================================

import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

enum LogoSize { sm, md, lg }

/// A logo composed of 4 colored dots + "AppleNet" text.
/// Named [AppleNetDotsLogo] to avoid conflict with the
/// icon-based [AppleNetLogo] in app_logo.dart.
class AppleNetDotsLogo extends StatelessWidget {
  final LogoSize size;
  final bool animated;

  const AppleNetDotsLogo({
    super.key,
    this.size = LogoSize.md,
    this.animated = false,
  });

  @override
  Widget build(BuildContext context) {
    if (animated) {
      return _AnimatedDotsLogo(size: size);
    }

    return _DotsLogoContent(size: size);
  }
}

// ============================================
// Static logo content
// ============================================

class _DotsLogoContent extends StatelessWidget {
  final LogoSize size;

  const _DotsLogoContent({required this.size});

  double get dotSize {
    switch (size) {
      case LogoSize.sm:
        return 8.0;
      case LogoSize.md:
        return 12.0;
      case LogoSize.lg:
        return 18.0;
    }
  }

  double get fontSize {
    switch (size) {
      case LogoSize.sm:
        return 16.0;
      case LogoSize.md:
        return 22.0;
      case LogoSize.lg:
        return 32.0;
    }
  }

  double get spacing {
    switch (size) {
      case LogoSize.sm:
        return 3.0;
      case LogoSize.md:
        return 4.0;
      case LogoSize.lg:
        return 6.0;
    }
  }

  double get dotTextGap {
    switch (size) {
      case LogoSize.sm:
        return 6.0;
      case LogoSize.md:
        return 8.0;
      case LogoSize.lg:
        return 12.0;
    }
  }

  static const _dotColors = [
    Color(0xFFEF4444), // red
    Color(0xFF3B82F6), // blue
    Color(0xFFF59E0B), // amber/yellow
    Color(0xFF22C55E), // green
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Dots row
        Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(_dotColors.length, (index) {
            return Padding(
              padding: EdgeInsets.only(
                left: index > 0 ? spacing : 0,
              ),
              child: Container(
                width: dotSize,
                height: dotSize,
                decoration: BoxDecoration(
                  color: _dotColors[index],
                  shape: BoxShape.circle,
                ),
              ),
            );
          }),
        ),
        SizedBox(width: dotTextGap),
        // Text
        Text(
          'AppleNet',
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            fontFamily: 'NotoSansArabic',
            color: AppColors.textPrimary,
            letterSpacing: -0.5,
          ),
        ),
      ],
    );
  }
}

// ============================================
// Animated version with staggered dot entrance
// ============================================

class _AnimatedDotsLogo extends StatefulWidget {
  final LogoSize size;

  const _AnimatedDotsLogo({required this.size});

  @override
  State<_AnimatedDotsLogo> createState() => _AnimatedDotsLogoState();
}

class _AnimatedDotsLogoState extends State<_AnimatedDotsLogo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  static const _dotColors = [
    Color(0xFFEF4444), // red
    Color(0xFF3B82F6), // blue
    Color(0xFFF59E0B), // amber
    Color(0xFF22C55E), // green
  ];

  double get dotSize {
    switch (widget.size) {
      case LogoSize.sm:
        return 8.0;
      case LogoSize.md:
        return 12.0;
      case LogoSize.lg:
        return 18.0;
    }
  }

  double get fontSize {
    switch (widget.size) {
      case LogoSize.sm:
        return 16.0;
      case LogoSize.md:
        return 22.0;
      case LogoSize.lg:
        return 32.0;
    }
  }

  double get spacing {
    switch (widget.size) {
      case LogoSize.sm:
        return 3.0;
      case LogoSize.md:
        return 4.0;
      case LogoSize.lg:
        return 6.0;
    }
  }

  double get dotTextGap {
    switch (widget.size) {
      case LogoSize.sm:
        return 6.0;
      case LogoSize.md:
        return 8.0;
      case LogoSize.lg:
        return 12.0;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Animated dots
        ...List.generate(_dotColors.length, (index) {
          final begin = index * 0.12;
          final end = begin + 0.3;

          final scaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
            CurvedAnimation(
              parent: _controller,
              curve: Interval(begin, end, curve: Curves.elasticOut),
            ),
          );

          final fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
            CurvedAnimation(
              parent: _controller,
              curve: Interval(begin, end, curve: Curves.easeOut),
            ),
          );

          return Padding(
            padding: EdgeInsets.only(left: index > 0 ? spacing : 0),
            child: AnimatedBuilder(
              animation: Listenable.merge([scaleAnimation, fadeAnimation]),
              builder: (context, child) {
                return Opacity(
                  opacity: fadeAnimation.value,
                  child: Transform.scale(
                    scale: scaleAnimation.value,
                    child: child,
                  ),
                );
              },
              child: Container(
                width: dotSize,
                height: dotSize,
                decoration: BoxDecoration(
                  color: _dotColors[index],
                  shape: BoxShape.circle,
                ),
              ),
            ),
          );
        }),

        SizedBox(width: dotTextGap),

        // Text fade + slide in
        AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final textFade = Tween<double>(begin: 0.0, end: 1.0).animate(
              CurvedAnimation(
                parent: _controller,
                curve: const Interval(0.4, 0.8, curve: Curves.easeOut),
              ),
            );
            final textSlide = Tween<Offset>(
              begin: const Offset(0.2, 0),
              end: Offset.zero,
            ).animate(
              CurvedAnimation(
                parent: _controller,
                curve: const Interval(0.4, 0.8, curve: Curves.easeOut),
              ),
            );

            return Opacity(
              opacity: textFade.value,
              child: FractionalTranslation(
                translation: textSlide.value,
                child: child,
              ),
            );
          },
          child: Text(
            'AppleNet',
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w900,
              fontFamily: 'NotoSansArabic',
              color: AppColors.textPrimary,
              letterSpacing: -0.5,
            ),
          ),
        ),
      ],
    );
  }
}
