import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

enum LauncherThemePreset {
  cyberCyan(
    label: 'Cyber Cyan',
    primary: Color(0xFF00E5FF),
    secondary: Color(0xFFFFA033),
    glow: Color(0xFF00E5FF),
  ),
  sportAmber(
    label: 'Sport Amber',
    primary: Color(0xFFFFA033),
    secondary: Color(0xFF00E5FF),
    glow: Color(0xFFFFA033),
  ),
  emeraldNight(
    label: 'Emerald Night',
    primary: Color(0xFF00E676),
    secondary: Color(0xFF00E5FF),
    glow: Color(0xFF00E676),
  );

  const LauncherThemePreset({
    required this.label,
    required this.primary,
    required this.secondary,
    required this.glow,
  });

  final String label;
  final Color primary;
  final Color secondary;
  final Color glow;

  LauncherThemePreset next() {
    const values = LauncherThemePreset.values;
    return values[(index + 1) % values.length];
  }
}

class LauncherColors {
  LauncherColors._();

  // Brighter, richer luxury midnight slate & sapphire palette
  static const Color background = Color(0xFF101828);
  static const Color backgroundLighter = Color(0xFF18243C);
  static const Color cardSurface = Color(0xFF1A253B);
  static const Color cardSurfaceElevated = Color(0xFF23314D);
  static const Color cardBorder = Color(0xFF324466);
  static const Color cyan = Color(0xFF00E5FF);
  static const Color amber = Color(0xFFFFA033);
  static const Color emerald = Color(0xFF00E676);
  static const Color danger = Color(0xFFFF4D5A);
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFFB4C2D9);
  static const Color textMuted = Color(0xFF7789A8);
}

class LauncherTypography {
  LauncherTypography._();

  static TextStyle display({
    double size = 48,
    FontWeight weight = FontWeight.w700,
    Color color = LauncherColors.textPrimary,
    double letterSpacing = 0.5,
  }) {
    return GoogleFonts.orbitron(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static TextStyle heading({
    double size = 18,
    FontWeight weight = FontWeight.w700,
    Color color = LauncherColors.textPrimary,
    double letterSpacing = 0.4,
  }) {
    return GoogleFonts.rajdhani(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static TextStyle body({
    double size = 14,
    FontWeight weight = FontWeight.w500,
    Color color = LauncherColors.textSecondary,
    double letterSpacing = 0.2,
  }) {
    return GoogleFonts.exo2(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
    );
  }
}
