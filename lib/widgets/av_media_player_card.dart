import 'package:flutter/material.dart';

class AvMediaPlayerCard extends StatelessWidget {
  final bool isPlaying;
  final double progress;
  final String activeApp;
  final String trackTitle;
  final String trackArtist;
  final String elapsedText;
  final String durationText;
  final Color accent;
  final Color textPrimary;
  final Color textSecondary;
  final BoxDecoration? cardDecoration;
  final bool isArabic;
  final Widget leadingIcon;
  final List<Widget> bottomShortcuts;
  final VoidCallback onOpenMediaSync;
  final VoidCallback onPlayPause;
  final VoidCallback onNextTrack;
  final VoidCallback onPreviousTrack;

  const AvMediaPlayerCard({
    super.key,
    required this.isPlaying,
    required this.progress,
    required this.activeApp,
    required this.trackTitle,
    required this.trackArtist,
    required this.elapsedText,
    required this.durationText,
    required this.accent,
    required this.leadingIcon,
    required this.onOpenMediaSync,
    required this.onPlayPause,
    required this.onNextTrack,
    required this.onPreviousTrack,
    this.textPrimary = Colors.white,
    this.textSecondary = const Color(0xFF94A3B8),
    this.cardDecoration,
    this.isArabic = false,
    this.bottomShortcuts = const [],
  });

  @override
  Widget build(BuildContext context) {
    final clampedProgress = progress.clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: cardDecoration ??
          BoxDecoration(
            color: const Color(0xFF0F172A).withValues(alpha: 0.90),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: accent.withValues(alpha: 0.35)),
          ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: accent.withValues(alpha: 0.45),
                    width: 1.2,
                  ),
                ),
                child: leadingIcon,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      trackTitle.isNotEmpty ? trackTitle : activeApp,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: textPrimary,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    GestureDetector(
                      onTap: onOpenMediaSync,
                      child: Row(
                        children: [
                          Icon(
                            isPlaying
                                ? Icons.graphic_eq_rounded
                                : Icons.sync_rounded,
                            size: 13,
                            color: accent,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              trackArtist.isNotEmpty
                                  ? '$activeApp • $trackArtist'
                                  : (isArabic
                                      ? 'اضغط هنا لتفعيل مزامنة الميديا'
                                      : 'Tap here to enable Media Sync'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: accent,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Column(
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final barWidth = constraints.maxWidth;
                  final thumbX =
                      (barWidth * clampedProgress).clamp(6.0, barWidth - 6.0);
                  return SizedBox(
                    height: 18,
                    width: barWidth,
                    child: Stack(
                      alignment: Alignment.centerLeft,
                      children: [
                        Container(
                          height: 8,
                          width: barWidth,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        Container(
                          height: 8,
                          width: barWidth * clampedProgress,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            gradient: LinearGradient(
                              colors: [
                                accent.withValues(alpha: 0.75),
                                accent,
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: accent.withValues(alpha: 0.55),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                        ),
                        Positioned(
                          left: thumbX - 7,
                          child: Container(
                            width: 14,
                            height: 14,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                              border: Border.all(color: accent, width: 2.5),
                              boxShadow: [
                                BoxShadow(
                                  color: accent.withValues(alpha: 0.7),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 2),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    elapsedText,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: textSecondary,
                    ),
                  ),
                  Text(
                    durationText,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _AvLargeControlButton(
                icon: Icons.skip_previous_rounded,
                size: 54,
                iconSize: 32,
                accent: accent,
                textPrimary: textPrimary,
                isPrimary: false,
                onTap: onPreviousTrack,
              ),
              const SizedBox(width: 24),
              _AvLargeControlButton(
                icon: isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                size: 68,
                iconSize: 40,
                accent: accent,
                textPrimary: textPrimary,
                isPrimary: true,
                onTap: onPlayPause,
              ),
              const SizedBox(width: 24),
              _AvLargeControlButton(
                icon: Icons.skip_next_rounded,
                size: 54,
                iconSize: 32,
                accent: accent,
                textPrimary: textPrimary,
                isPrimary: false,
                onTap: onNextTrack,
              ),
            ],
          ),
          if (bottomShortcuts.isNotEmpty)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: bottomShortcuts,
            ),
        ],
      ),
    );
  }
}

class _AvLargeControlButton extends StatelessWidget {
  final IconData icon;
  final double size;
  final double iconSize;
  final Color accent;
  final Color textPrimary;
  final bool isPrimary;
  final VoidCallback onTap;

  const _AvLargeControlButton({
    required this.icon,
    required this.size,
    required this.iconSize,
    required this.accent,
    required this.textPrimary,
    required this.isPrimary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: isPrimary
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      accent.withValues(alpha: 0.95),
                      accent.withValues(alpha: 0.55),
                    ],
                  )
                : null,
            color: isPrimary ? null : Colors.white.withValues(alpha: 0.08),
            border: Border.all(
              color: isPrimary
                  ? Colors.white.withValues(alpha: 0.55)
                  : accent.withValues(alpha: 0.45),
              width: isPrimary ? 2.0 : 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: isPrimary
                    ? accent.withValues(alpha: 0.45)
                    : Colors.black.withValues(alpha: 0.25),
                blurRadius: isPrimary ? 16 : 8,
                spreadRadius: isPrimary ? 1 : 0,
              ),
            ],
          ),
          child: Icon(
            icon,
            size: iconSize,
            color: isPrimary ? Colors.black : textPrimary,
          ),
        ),
      ),
    );
  }
}