import 'package:flutter/material.dart';

class AppColors {
  // Primary Green
  static const Color primary = Color(0xFF1B7A3D);
  static const Color primaryHover = Color(0xFF165E30);
  static const Color primaryActive = Color(0xFF134D28);
  static const Color secondaryGreen = Color(0xFF22A24D);
  static const Color lightGreen = Color(0xFFE8F5E9);
  static const Color greenShadow = Color(0x4D1B7A3D); // 30% opacity
  static const Color greenShadowHover = Color(0x661B7A3D); // 40% opacity

  // Backgrounds
  static const Color background = Colors.white;
  static const Color surface = Colors.white;
  static const Color surfaceVariant = Color(0xFFF5F5F5);
  static const Color backgroundGray = Color(0xFFF9FAFB);

  // Text
  static const Color textPrimary = Color(0xFF111827); // gray-900
  static const Color textSecondary = Color(0xFF6B7280); // gray-500
  static const Color textMuted = Color(0xFF9CA3AF); // gray-400

  // Borders
  static const Color border = Color(0xFFE5E7EB); // gray-200
  static const Color borderLight = Color(0xFFF3F4F6); // gray-100

  // Status
  static const Color destructive = Color(0xFFEF4444); // red-500
  static const Color warning = Color(0xFFF59E0B); // amber-500
  static const Color success = Color(0xFF22C55E); // green-500
  static const Color info = Color(0xFF3B82F6); // blue-500

  // Tier Colors
  static const Color tier200 = Color(0xFFA7F3D0); // emerald-200
  static const Color tier300 = Color(0xFF93C5FD); // sky-300
  static const Color tier500 = Color(0xFFFCD34D); // amber-300
  static const Color tier1000 = Color(0xFFFCA5A5); // red-300
  static const Color tier2000 = Color(0xFFD8B4FE); // purple-300

  // Admin
  static const Color adminOrange = Color(0xFFF97316); // orange-500

  // Glass
  static const Color glassBackground = Color(0xBFFFFFFF); // 75% white
  static const Color glassBorder = Color(0x1F1B7A3D); // 12% green
}

class AppSpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;
  static const double xxxl = 32.0;
}

class AppRadius {
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;
  static const double full = 999.0;
}

class AppSizes {
  static const double navHeight = 64.0;
  static const double headerHeight = 56.0;
  static const double fabSize = 48.0;
  static const double drawerWidth = 288.0;
  static const double iconSmall = 16.0;
  static const double iconMedium = 20.0;
  static const double iconLarge = 24.0;
}
