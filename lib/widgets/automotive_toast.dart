import 'package:flutter/material.dart';

import '../theme/launcher_theme.dart';

/// Non-intrusive top-center pill notification for TS10 launches and preview feedback.
class AutomotiveToast extends StatelessWidget {
  const AutomotiveToast({
    super.key,
    required this.message,
    required this.accentColor,
  });

  final String? message;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        transitionBuilder: (child, anim) => FadeTransition(
          opacity: anim,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, -0.25),
              end: Offset.zero,
            ).animate(anim),
            child: child,
          ),
        ),
        child: message == null
            ? const SizedBox.shrink()
            : Container(
                key: ValueKey(message),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: LauncherColors.cardSurfaceElevated.withValues(alpha: 0.96),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: accentColor.withValues(alpha: 0.7),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.55),
                      blurRadius: 16,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.info_outline_rounded, size: 18, color: accentColor),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        message!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: LauncherTypography.body(
                          size: 13,
                          weight: FontWeight.w600,
                          color: LauncherColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
