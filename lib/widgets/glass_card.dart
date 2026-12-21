import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/launcher_theme.dart';

class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.borderRadius = 22,
    this.accentGlow,
    this.borderColor = LauncherColors.cardBorder,
    this.opacity = 0.42,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? accentGlow;
  final Color borderColor;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final effectiveBorder = accentGlow != null
        ? accentGlow!.withValues(alpha: 0.55)
        : Colors.white.withValues(alpha: 0.14);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.48),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
          if (accentGlow != null)
            BoxShadow(
              color: accentGlow!.withValues(alpha: 0.18),
              blurRadius: 32,
              spreadRadius: 1,
            ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(borderRadius),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  const Color(0xFF263859).withValues(alpha: opacity + 0.14),
                  const Color(0xFF131D31).withValues(alpha: opacity + 0.18),
                  const Color(0xFF0B111E).withValues(alpha: opacity + 0.28),
                ],
                stops: const [0.0, 0.5, 1.0],
              ),
              border: Border.all(
                color: effectiveBorder,
                width: 1.25,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
