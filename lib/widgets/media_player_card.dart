import 'package:flutter/material.dart';
import 'av_media_player_card.dart';
import 'official_app_icon.dart';
import '../services/android_system_bridge.dart';

class MediaPlayerCard extends StatelessWidget {
  final bool isArabic;
  final bool isPlaying;
  final double progress;
  final String activeApp;
  final String trackTitle;
  final String trackArtist;
  final String elapsedText;
  final String durationText;
  final Color accent;
  final bool isDaytime;
  final List<String> dockShortcutIds;
  final Object? preferredMedia;
  final VoidCallback onPlayPause;
  final VoidCallback onNextTrack;
  final VoidCallback onPreviousTrack;
  final void Function(int slotIndex)? onRequestReplaceShortcut;
  final VoidCallback? onOpenMediaSync;

  const MediaPlayerCard({
    super.key,
    required this.isArabic,
    required this.isPlaying,
    required this.progress,
    required this.activeApp,
    required this.trackTitle,
    required this.trackArtist,
    required this.elapsedText,
    required this.durationText,
    required this.accent,
    required this.isDaytime,
    required this.dockShortcutIds,
    required this.preferredMedia,
    required this.onPlayPause,
    required this.onNextTrack,
    required this.onPreviousTrack,
    this.onRequestReplaceShortcut,
    this.onOpenMediaSync,
  });

  String _resolvePreferredLabel() {
    final pref = preferredMedia;
    if (pref == null) return '';
    if (pref is String) return pref;
    try {
      final dynamic d = pref;
      final label = (d.label ?? d.name ?? d.title ?? d.packageName ?? d.id)
          ?.toString();
      if (label != null && label.isNotEmpty) return label;
    } catch (_) {}
    return pref.toString();
  }

  Widget _buildShortcutTile(
    BuildContext context,
    String id,
    int index,
    bool isPreferred,
  ) {
    Widget childIcon;
    try {
      final dynamic shortcutApp = _tryCreateShortcutApp(id);
      if (shortcutApp != null) {
        childIcon = OfficialAppIcon(app: shortcutApp, size: 32);
      } else {
        childIcon = Icon(Icons.apps_rounded, size: 24, color: accent);
      }
    } catch (_) {
      childIcon = Icon(Icons.apps_rounded, size: 24, color: accent);
    }

    return Tooltip(
      message: id,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onRequestReplaceShortcut == null
              ? null
              : () => onRequestReplaceShortcut!(index),
          borderRadius: BorderRadius.circular(10),
          splashColor: accent.withValues(alpha: 0.14),
          highlightColor: Colors.transparent,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                childIcon,
                if (isPreferred)
                  Container(
                    margin: const EdgeInsets.only(top: 2),
                    width: 14,
                    height: 2.5,
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

    Object? _tryCreateShortcutApp(String id) {
    final k = id.toLowerCase();
    final pkg = _packageForId(k);
    final label = _labelForId(k);
    final fallbackKey = _fallbackKeyForId(k);
    try {
      return CarShortcutApp(
        id: k,
        name: label,
        androidPackage: pkg,
        webFallback: fallbackKey,
      );
    } catch (_) {
      return null;
    }
  }

  String _labelForId(String k) {
    if (k.contains('map') || k.contains('nav') || k.contains('gps')) {
      return 'Maps';
    }
    if (k.contains('anghami')) return 'Anghami';
    if (k.contains('spotify')) return 'Spotify';
    if (k.contains('youtube')) return 'YouTube';
    if (k.contains('carplay') || k.contains('auto')) return 'CarPlay';
    if (k.contains('radio') || k.contains('fm')) return 'Radio';
    return k.isEmpty ? 'App' : k;
  }

  String _fallbackKeyForId(String k) {
    if (k.contains('map') || k.contains('nav') || k.contains('gps')) {
      return 'maps';
    }
    if (k.contains('anghami')) return 'anghami';
    if (k.contains('spotify')) return 'spotify';
    if (k.contains('youtube')) return 'youtube';
    if (k.contains('carplay') || k.contains('auto')) return 'carplay';
    if (k.contains('radio') || k.contains('fm')) return 'radio';
    return 'apps';
  }

  String _packageForId(String k) {
    if (k.contains('map') || k.contains('nav') || k.contains('gps')) {
      return 'com.google.android.apps.maps';
    }
    if (k.contains('anghami')) return 'com.anghami';
    if (k.contains('spotify')) return 'com.spotify.music';
    if (k.contains('youtube')) return 'com.google.android.youtube';
    if (k.contains('carplay') || k.contains('auto')) {
      return 'com.zjinnova.zlink';
    }
    if (k.contains('radio') || k.contains('fm')) return 'com.tw.radio';
    if (k.contains('soundcloud')) return 'com.soundcloud.android';
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final textPrimary = isDaytime ? const Color(0xFF0F172A) : Colors.white;
    final textSecondary =
        isDaytime ? const Color(0xFF475569) : const Color(0xFF94A3B8);
    final preferredLabel = _resolvePreferredLabel().toLowerCase();

    final shortcuts = <Widget>[];
    final items = dockShortcutIds.take(4).toList();
    for (var i = 0; i < items.length; i++) {
      final id = items[i];
      final isPreferred =
          preferredLabel.isNotEmpty && id.toLowerCase().contains(preferredLabel);
      shortcuts.add(_buildShortcutTile(context, id, i, isPreferred));
    }

    return AvMediaPlayerCard(
      isPlaying: isPlaying,
      progress: progress,
      activeApp: activeApp,
      trackTitle: trackTitle,
      trackArtist: trackArtist,
      elapsedText: elapsedText,
      durationText: durationText,
      accent: accent,
      textPrimary: textPrimary,
      textSecondary: textSecondary,
      isArabic: isArabic,
      leadingIcon: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.asset(
          'assets/images/app_icon.png',
          width: 36,
          height: 36,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Icon(
            isPlaying ? Icons.music_note_rounded : Icons.library_music_rounded,
            size: 28,
            color: accent,
          ),
        ),
      ),
      bottomShortcuts: shortcuts,
      onOpenMediaSync: onOpenMediaSync ??
          () {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  isArabic
                      ? 'تأكد من تفعيل صلاحية الوصول للإشعارات من إعدادات النظام'
                      : 'Enable Notification Access in system settings for Media Sync',
                ),
                duration: const Duration(seconds: 2),
              ),
            );
          },
      onPlayPause: onPlayPause,
      onNextTrack: onNextTrack,
      onPreviousTrack: onPreviousTrack,
    );
  }
}