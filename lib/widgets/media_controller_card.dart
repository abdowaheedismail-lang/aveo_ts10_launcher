import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../state/launcher_controller.dart';
import '../theme/launcher_theme.dart';
import 'glass_card.dart';

class MediaControllerCard extends StatelessWidget {
  const MediaControllerCard({
    super.key,
    required this.controller,
  });

  final LauncherController controller;

  @override
  Widget build(BuildContext context) {
    final accent = controller.accentColor;
    final secondary = controller.secondaryAccent;
    final track = controller.currentTrack;

    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      borderRadius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _AlbumArtThumb(
                primary: track.artPrimary,
                secondary: track.artSecondary,
                accentColor: accent,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      track.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LauncherTypography.heading(
                        size: 18,
                        weight: FontWeight.w700,
                        color: LauncherColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      track.artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LauncherTypography.body(
                        size: 12,
                        color: LauncherColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _AnimatedEqualizer(
                      isPlaying: controller.isPlaying,
                      accentColor: accent,
                      secondaryColor: secondary,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _TransportButton(
                icon: Icons.skip_previous_rounded,
                size: 44,
                iconSize: 25,
                onTap: controller.previousTrack,
                accentColor: accent,
              ),
              const SizedBox(width: 20),
              _TransportButton(
                icon: controller.isPlaying
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
                size: 54,
                iconSize: 30,
                isPrimary: true,
                onTap: controller.togglePlayPause,
                accentColor: accent,
              ),
              const SizedBox(width: 20),
              _TransportButton(
                icon: Icons.skip_next_rounded,
                size: 44,
                iconSize: 25,
                onTap: controller.nextTrack,
                accentColor: accent,
              ),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              Text(
                track.elapsedLabel,
                style: LauncherTypography.heading(
                  size: 11,
                  color: LauncherColors.textSecondary,
                ),
              ),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 3.5,
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                    overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
                    activeTrackColor: accent,
                    inactiveTrackColor: Colors.white.withValues(alpha: 0.18),
                    thumbColor: Colors.white,
                  ),
                  child: Slider(
                    value: controller.trackProgress,
                    onChanged: controller.setTrackProgress,
                  ),
                ),
              ),
              Text(
                track.durationLabel,
                style: LauncherTypography.heading(
                  size: 11,
                  color: LauncherColors.textSecondary,
                ),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: _ColorShortcutTile(
                  icon: Icons.play_arrow_rounded,
                  bgColor: const Color(0xFFFF0033),
                  iconColor: Colors.white,
                  tooltip: 'YouTube',
                  onTap: controller.openYouTube,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ColorShortcutTile(
                  icon: Icons.graphic_eq_rounded,
                  bgColor: const Color(0xFF1DB954),
                  iconColor: Colors.black,
                  tooltip: 'Spotify',
                  onTap: controller.openSpotify,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ColorShortcutTile(
                  icon: Icons.radio_rounded,
                  bgColor: const Color(0xFFFF7A00),
                  iconColor: Colors.white,
                  tooltip: 'FM Radio',
                  onTap: controller.openRadio,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ColorShortcutTile(
                  icon: Icons.tune_rounded,
                  bgColor: Colors.white.withValues(alpha: 0.12),
                  iconColor: accent,
                  tooltip: 'Settings',
                  onTap: controller.openSystemSettings,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AlbumArtThumb extends StatelessWidget {
  const _AlbumArtThumb({
    required this.primary,
    required this.secondary,
    required this.accentColor,
  });

  final Color primary;
  final Color secondary;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [primary, secondary],
        ),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.6),
          width: 1.3,
        ),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: 0.3),
            blurRadius: 14,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: Image.asset(
          'assets/images/album_cover.jpg',
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => const Center(
            child: Icon(Icons.album_rounded, color: Colors.white, size: 32),
          ),
        ),
      ),
    );
  }
}

class _AnimatedEqualizer extends StatefulWidget {
  const _AnimatedEqualizer({
    required this.isPlaying,
    required this.accentColor,
    required this.secondaryColor,
  });

  final bool isPlaying;
  final Color accentColor;
  final Color secondaryColor;

  @override
  State<_AnimatedEqualizer> createState() => _AnimatedEqualizerState();
}

class _AnimatedEqualizerState extends State<_AnimatedEqualizer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    if (widget.isPlaying) {
      _anim.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant _AnimatedEqualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying && !_anim.isAnimating) {
      _anim.repeat();
    } else if (!widget.isPlaying && _anim.isAnimating) {
      _anim.stop();
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const barCount = 16;
    return AnimatedBuilder(
      animation: _anim,
      builder: (context, _) {
        return SizedBox(
          height: 18,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(barCount, (i) {
              final phase = _anim.value * math.pi * 2 + i * 0.65;
              final height = widget.isPlaying
                  ? 4.0 + ((math.sin(phase) + 1) * 0.5) * 14.0
                  : 4.0;
              final color = i % 4 == 0 ? widget.secondaryColor : widget.accentColor;

              return Container(
                width: 3,
                height: height,
                margin: const EdgeInsets.only(right: 2.5),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(2),
                ),
              );
            }),
          ),
        );
      },
    );
  }
}

class _TransportButton extends StatelessWidget {
  const _TransportButton({
    required this.icon,
    required this.size,
    required this.iconSize,
    required this.onTap,
    required this.accentColor,
    this.isPrimary = false,
  });

  final IconData icon;
  final double size;
  final double iconSize;
  final VoidCallback onTap;
  final Color accentColor;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isPrimary
          ? accentColor.withValues(alpha: 0.28)
          : Colors.white.withValues(alpha: 0.08),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: isPrimary
                  ? accentColor.withValues(alpha: 0.95)
                  : Colors.white.withValues(alpha: 0.18),
              width: isPrimary ? 1.8 : 1.0,
            ),
            boxShadow: isPrimary
                ? [
                    BoxShadow(
                      color: accentColor.withValues(alpha: 0.42),
                      blurRadius: 20,
                    ),
                  ]
                : null,
          ),
          child: Icon(
            icon,
            size: iconSize,
            color: isPrimary ? Colors.white : LauncherColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _ColorShortcutTile extends StatelessWidget {
  const _ColorShortcutTile({
    required this.icon,
    required this.bgColor,
    required this.iconColor,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final Color bgColor;
  final Color iconColor;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.16),
              ),
            ),
            child: Icon(icon, size: 21, color: iconColor),
          ),
        ),
      ),
    );
  }
}
