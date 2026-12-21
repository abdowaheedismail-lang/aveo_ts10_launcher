import 'package:flutter/material.dart';

class AmbientPreset {
  final String name;
  final Color primary;
  final Color secondary;

  const AmbientPreset({
    required this.name,
    required this.primary,
    required this.secondary,
  });
}

class AppColors {
  static const Color bgObsidian = Color(0xFF05080F);
  static const Color panelSurface = Color(0xFF0B111E);
  static const Color cardGlassDark = Color(0xD90E1626);
  static const Color cardGlassDay = Color(0xCC13263E);
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFF94A3B8);

  static const List<AmbientPreset> presets = [
    AmbientPreset(
      name: 'MBUX Ice Blue',
      primary: Color(0xFF00E5FF),
      secondary: Color(0xFF2979FF),
    ),
    AmbientPreset(
      name: 'AMG Violet',
      primary: Color(0xFFD500F9),
      secondary: Color(0xFF00E5FF),
    ),
    AmbientPreset(
      name: 'Solar Amber',
      primary: Color(0xFFFF9100),
      secondary: Color(0xFFFF3D00),
    ),
    AmbientPreset(
      name: 'Emerald Night',
      primary: Color(0xFF00E676),
      secondary: Color(0xFF00B0FF),
    ),
  ];
}

class AppTheme {
  static ThemeData get luxuryDarkTheme {
    return ThemeData.dark().copyWith(
      scaffoldBackgroundColor: AppColors.bgObsidian,
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFF00E5FF),
        surface: AppColors.panelSurface,
      ),
    );
  }

  static BoxDecoration luxuryCard({
    required Color accent,
    required bool isDaytime,
    double radius = 22,
  }) {
    return BoxDecoration(
      color: isDaytime ? AppColors.cardGlassDay : AppColors.cardGlassDark,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: isDaytime
            ? Colors.white.withOpacity(0.18)
            : Colors.white.withOpacity(0.08),
        width: 1.2,
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.5),
          blurRadius: 22,
          offset: const Offset(0, 8),
        ),
      ],
    );
  }
}
