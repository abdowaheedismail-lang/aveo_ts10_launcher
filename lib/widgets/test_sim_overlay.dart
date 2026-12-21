import 'package:flutter/material.dart';

import '../state/launcher_controller.dart';
import '../theme/launcher_theme.dart';
import 'glass_card.dart';

/// Discreet floating top-left "Test Sim" toggle + collapsible simulation overlay
/// for testing 0-160 KM/H speed, headlights, road animation, and media playback.
class TestSimOverlay extends StatelessWidget {
  const TestSimOverlay({
    super.key,
    required this.controller,
  });

  final LauncherController controller;

  @override
  Widget build(BuildContext context) {
    final isActive = controller.isSimActive;
    final isExpanded = controller.isSimPanelExpanded;
    final accent = controller.accentColor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Discreet floating toggle button in top-left corner
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: controller.toggleSimMode,
                borderRadius: BorderRadius.circular(14),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: isActive
                        ? LauncherColors.amber.withValues(alpha: 0.22)
                        : LauncherColors.cardSurface.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isActive
                          ? LauncherColors.amber
                          : LauncherColors.cardBorder,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.4),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isActive
                            ? Icons.tune_rounded
                            : Icons.science_outlined,
                        size: 15,
                        color: isActive
                            ? LauncherColors.amber
                            : LauncherColors.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        isActive ? 'Test Sim ON' : 'Test Sim',
                        style: LauncherTypography.heading(
                          size: 12,
                          weight: FontWeight.w700,
                          color: isActive
                              ? LauncherColors.amber
                              : LauncherColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (isActive) ...[
              const SizedBox(width: 6),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: controller.toggleSimPanelExpanded,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: LauncherColors.cardSurface.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: LauncherColors.cardBorder),
                    ),
                    child: Icon(
                      isExpanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      size: 18,
                      color: LauncherColors.textPrimary,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),

        // Sleek simulation overlay panel
        if (isActive && isExpanded) ...[
          const SizedBox(height: 8),
          SizedBox(
            width: 350,
            child: GlassCard(
              padding: const EdgeInsets.all(14),
              borderRadius: 18,
              accentGlow: LauncherColors.amber,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.speed_rounded,
                        size: 16,
                        color: LauncherColors.amber,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'SIMULATION MODE',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: LauncherTypography.heading(
                            size: 13,
                            weight: FontWeight.w700,
                            color: LauncherColors.amber,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${controller.simSpeedKmh.round()} KM/H',
                        style: LauncherTypography.display(
                          size: 14,
                          weight: FontWeight.w700,
                          color: LauncherColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: LauncherColors.amber,
                      inactiveTrackColor: LauncherColors.cardBorder,
                      thumbColor: Colors.white,
                      overlayColor: LauncherColors.amber.withValues(alpha: 0.2),
                      trackHeight: 4,
                    ),
                    child: Slider(
                      value: controller.simSpeedKmh,
                      min: 0,
                      max: 160,
                      divisions: 160,
                      onChanged: controller.setSimSpeed,
                    ),
                  ),
                  // Quick preset speed chips
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [0, 40, 80, 120, 160].map((preset) {
                      final selected = controller.simSpeedKmh.round() == preset;
                      return InkWell(
                        onTap: () => controller.setSimSpeed(preset.toDouble()),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? LauncherColors.amber.withValues(alpha: 0.22)
                                : LauncherColors.background,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: selected
                                  ? LauncherColors.amber
                                  : LauncherColors.cardBorder,
                            ),
                          ),
                          child: Text(
                            '$preset',
                            style: LauncherTypography.heading(
                              size: 12,
                              weight: FontWeight.w700,
                              color: selected
                                  ? LauncherColors.amber
                                  : LauncherColors.textSecondary,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  const Divider(color: LauncherColors.cardBorder, height: 1),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: controller.togglePlayPause,
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: accent.withValues(alpha: 0.5),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  controller.isPlaying
                                      ? Icons.pause_circle_filled_rounded
                                      : Icons.play_circle_fill_rounded,
                                  size: 18,
                                  color: accent,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    controller.isPlaying
                                        ? 'Pause Media'
                                        : 'Play Media',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: LauncherTypography.heading(
                                      size: 12,
                                      weight: FontWeight.w700,
                                      color: LauncherColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: controller.nextTrack,
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: LauncherColors.background,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: LauncherColors.cardBorder,
                            ),
                          ),
                          child: Text(
                            'Next Track',
                            style: LauncherTypography.heading(
                              size: 12,
                              weight: FontWeight.w700,
                              color: LauncherColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
