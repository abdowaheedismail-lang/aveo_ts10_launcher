import 'package:flutter/material.dart';

import '../state/launcher_controller.dart';
import '../theme/launcher_theme.dart';
import 'glass_card.dart';

class LeftDock extends StatelessWidget {
  const LeftDock({
    super.key,
    required this.controller,
    required this.onOpenAppDrawer,
  });

  final LauncherController controller;
  final VoidCallback onOpenAppDrawer;

  @override
  Widget build(BuildContext context) {
    final accent = controller.accentColor;

    return GlassCard(
      padding: const EdgeInsets.fromLTRB(8, 44, 8, 10),
      borderRadius: 24,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _DockButton(
            icon: Icons.home_rounded,
            label: 'Home',
            isActive: controller.activeDock == DockDestination.home,
            accentColor: accent,
            onTap: controller.selectHome,
          ),
          _DockButton(
            icon: Icons.map_rounded,
            label: 'Map',
            isActive: controller.activeDock == DockDestination.navigation,
            accentColor: const Color(0xFF38BDF8),
            onTap: controller.openNavigation,
          ),
          _DockButton(
            icon: Icons.radio_rounded,
            label: 'Radio',
            isActive: controller.activeDock == DockDestination.radio,
            accentColor: const Color(0xFFFF9E2C),
            onTap: controller.openRadio,
          ),
          _DockButton(
            icon: Icons.phone_in_talk_rounded,
            label: 'Phone',
            isActive: controller.activeDock == DockDestination.bluetooth,
            accentColor: const Color(0xFF34D399),
            onTap: controller.openBluetooth,
          ),
          _DockButton(
            icon: Icons.apps_rounded,
            label: 'Apps',
            isActive: controller.activeDock == DockDestination.apps,
            accentColor: const Color(0xFFA78BFA),
            onTap: onOpenAppDrawer,
          ),
          _DockButton(
            icon: Icons.settings_rounded,
            label: 'Settings',
            isActive: controller.activeDock == DockDestination.settings,
            accentColor: accent,
            onTap: controller.openSystemSettings,
          ),
        ],
      ),
    );
  }
}

class _DockButton extends StatefulWidget {
  const _DockButton({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.accentColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isActive;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  State<_DockButton> createState() => _DockButtonState();
}

class _DockButtonState extends State<_DockButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.isActive;
    final accent = widget.accentColor;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.92 : 1.0,
        duration: const Duration(milliseconds: 110),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: active
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      accent.withValues(alpha: 0.34),
                      accent.withValues(alpha: 0.14),
                    ],
                  )
                : null,
            color: active ? null : Colors.white.withValues(alpha: 0.05),
            border: Border.all(
              color: active
                  ? accent.withValues(alpha: 0.9)
                  : Colors.white.withValues(alpha: 0.12),
              width: active ? 1.5 : 1,
            ),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.36),
                      blurRadius: 18,
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                widget.icon,
                size: 26,
                color: active ? Colors.white : accent.withValues(alpha: 0.9),
                shadows: active
                    ? [Shadow(color: accent, blurRadius: 12)]
                    : null,
              ),
              const SizedBox(height: 3),
              Text(
                widget.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: LauncherTypography.heading(
                  size: 11,
                  weight: active ? FontWeight.w700 : FontWeight.w600,
                  color: active ? Colors.white : LauncherColors.textSecondary,
                  letterSpacing: 0.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
