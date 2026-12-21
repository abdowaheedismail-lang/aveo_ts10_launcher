import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../services/android_system_bridge.dart';
import '../theme/app_theme.dart';
import 'brand_app_icons.dart';

class MediaPlayerCard extends StatefulWidget {
  final bool isPlaying;
  final double progress;
  final String activeApp;
  final String trackTitle;
  final String trackArtist;
  final String elapsedText;
  final String durationText;
  final Color accent;
  final bool isDaytime;
  final bool isArabic;
  final List<String> dockShortcutIds;
  final CarShortcutApp preferredMedia;
  final VoidCallback onPlayPause;
  final VoidCallback onNextTrack;
  final VoidCallback onPreviousTrack;
  final void Function(int slotIndex) onRequestReplaceShortcut;

  const MediaPlayerCard({
    super.key,
    required this.isPlaying,
    required this.progress,
    required this.activeApp,
    required this.trackTitle,
    required this.trackArtist,
    required this.elapsedText,
    required this.durationText,
    required this.accent,
    required this.isDaytime,
    this.isArabic = false,
    required this.dockShortcutIds,
    required this.preferredMedia,
    required this.onPlayPause,
    required this.onNextTrack,
    required this.onPreviousTrack,
    required this.onRequestReplaceShortcut,
  });

  @override
  State<MediaPlayerCard> createState() => _MediaPlayerCardState();
}

class _MediaPlayerCardState extends State<MediaPlayerCard> {
  Timer? _waveTimer;
  double _phase = 0;

  @override
  void initState() {
    super.initState();
    _waveTimer = Timer.periodic(const Duration(milliseconds: 80), (_) {
      if (widget.isPlaying && mounted) {
        setState(() => _phase += 0.35);
      }
    });
  }

  @override
  void dispose() {
    _waveTimer?.cancel();
    super.dispose();
  }

  String _resolveAppIconId() {
    final app = widget.activeApp.toLowerCase();
    if (app.contains('anghami')) return 'anghami';
    if (app.contains('spotify')) return 'spotify';
    if (app.contains('youtube')) return 'youtube';
    if (app.contains('soundcloud')) return 'soundcloud';
    if (app.contains('radio')) return 'radio';
    return widget.preferredMedia.id;
  }

  @override
  Widget build(BuildContext context) {
    final mediaSlots = [1, 2, 3];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.luxuryCard(
        accent: widget.accent,
        isDaytime: widget.isDaytime,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              BrandAppIcon(
                appType: _resolveAppIconId(),
                size: 48,
                onTap: () =>
                    AndroidSystemBridge.launchShortcut(widget.preferredMedia),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${widget.activeApp} • ${widget.trackTitle}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                                        GestureDetector(
                      onTap: () => AndroidSystemBridge.openNotificationListenerSettings(),
                      child: Text(
                        widget.trackArtist.isNotEmpty
                            ? widget.trackArtist
                            : (widget.isArabic ? 'اضغط هنا لتفعيل مزامنة الميديا (الإشعارات)' : 'Tap to enable Media Sync (Notifications)'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          color: widget.accent,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      height: 16,
                      width: double.infinity,
                      child: CustomPaint(
                        painter: _VisualizerPainter(
                          phase: _phase,
                          isPlaying: widget.isPlaying,
                          accent: widget.accent,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                onPressed: widget.onPreviousTrack,
                icon: const Icon(Icons.skip_previous_rounded, size: 28),
                color: AppColors.textPrimary,
              ),
              const SizedBox(width: 16),
              GestureDetector(
                onTap: widget.onPlayPause,
                child: Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.accent.withOpacity(0.20),
                    border: Border.all(
                      color: widget.accent,
                      width: 1.5,
                    ),
                  ),
                  child: Icon(
                    widget.isPlaying
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    size: 26,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              IconButton(
                onPressed: widget.onNextTrack,
                icon: const Icon(Icons.skip_next_rounded, size: 28),
                color: AppColors.textPrimary,
              ),
            ],
          ),
          Row(
            children: [
              Text(widget.elapsedText,
                  style: const TextStyle(
                      fontSize: 10.5, color: AppColors.textSecondary)),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: widget.progress,
                      minHeight: 4,
                      backgroundColor: Colors.white.withOpacity(0.14),
                      valueColor: AlwaysStoppedAnimation<Color>(widget.accent),
                    ),
                  ),
                ),
              ),
              Text(widget.durationText,
                  style: const TextStyle(
                      fontSize: 10.5, color: AppColors.textSecondary)),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: mediaSlots.map((slotIdx) {
              final appId = widget.dockShortcutIds[slotIdx];
              final appObj = AndroidSystemBridge.getAppById(appId);
              return BrandAppIcon(
                appType: appId,
                size: 38,
                onTap: () => AndroidSystemBridge.launchShortcut(appObj),
                onLongPress: () => widget.onRequestReplaceShortcut(slotIdx),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _VisualizerPainter extends CustomPainter {
  final double phase;
  final bool isPlaying;
  final Color accent;

  _VisualizerPainter({
    required this.phase,
    required this.isPlaying,
    required this.accent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const bars = 26;
    final barWidth = size.width / (bars * 1.6);
    final midY = size.height / 2;

    for (int i = 0; i < bars; i++) {
      final norm = (i - bars / 2).abs() / (bars / 2);
      final envelope = (1.0 - norm * 0.72);
      final wave = isPlaying ? (sin(phase + i * 0.55) * 0.5 + 0.5) : 0.25;
      final barHeight =
          (size.height * envelope * (0.2 + wave * 0.8)).clamp(3.0, size.height);

      final paint = Paint()
        ..color = i < bars * 0.5 ? accent : Colors.white.withOpacity(0.32)
        ..strokeWidth = barWidth
        ..strokeCap = StrokeCap.round;

      final x = i * (size.width / bars) + barWidth;
      canvas.drawLine(
        Offset(x, midY - barHeight / 2),
        Offset(x, midY + barHeight / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _VisualizerPainter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.isPlaying != isPlaying ||
      oldDelegate.accent != accent;
}




