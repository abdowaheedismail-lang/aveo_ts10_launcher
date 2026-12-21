import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:url_launcher/url_launcher.dart';

/// Unified representation of an app entry shown in the TS10 App Drawer.
class LauncherAppEntry {
  const LauncherAppEntry({
    required this.name,
    required this.packageName,
    this.iconBytes,
    this.fallbackIcon = Icons.apps_rounded,
    this.accentColor,
    this.isSystemApp = false,
  });

  final String name;
  final String packageName;
  final Uint8List? iconBytes;
  final IconData fallbackIcon;
  final Color? accentColor;
  final bool isSystemApp;
}

/// Result returned after attempting to launch an Android package or TS10 module.
class LaunchAttemptResult {
  const LaunchAttemptResult({
    required this.launched,
    required this.message,
    this.packageName,
  });

  final bool launched;
  final String message;
  final String? packageName;
}

/// Handles Android head-unit app discovery and TS10 system package launches,
/// with clean fallback behavior for desktop/web preview mode.
class Ts10LauncherService {
  static const List<String> radioPackages = [
    'com.tw.radio',
    'com.syu.radio',
    'com.ts.radio',
    'com.android.fmradio',
    'com.qf.radio',
  ];

  static const List<String> bluetoothPackages = [
    'com.tw.bt',
    'com.syu.bt',
    'com.ts.bt',
    'com.tw.btmusic',
    'com.syu.btav',
  ];

  static const List<String> navigationPackages = [
    'com.google.android.apps.maps',
    'com.waze',
    'com.sygic.aura',
    'com.here.app.maps',
  ];

  static const List<String> youtubePackages = [
    'com.google.android.youtube',
    'app.revanced.android.youtube',
    'com.vanced.android.youtube',
    'com.google.android.apps.youtube.music',
  ];

  static const List<String> settingsPackages = [
    'com.android.settings',
    'com.tw.carsettings',
    'com.syu.settings',
    'com.ts.carsettings',
  ];

  static bool get isAndroidDevice =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Attempts to launch the first installed package from [candidates].
  Future<LaunchAttemptResult> launchFirstAvailable({
    required String featureLabel,
    required List<String> candidates,
    Uri? webFallbackUri,
  }) async {
    if (!isAndroidDevice) {
      if (webFallbackUri != null) {
        try {
          await launchUrl(webFallbackUri, mode: LaunchMode.externalApplication);
        } catch (_) {
          // Ignore web launch failure in sandboxed previews; return toast anyway.
        }
      }
      return LaunchAttemptResult(
        launched: false,
        packageName: candidates.first,
        message:
            'Preview Mode: Would launch $featureLabel (${candidates.first}) on TS10',
      );
    }

    for (final packageName in candidates) {
      final isInstalled = await InstalledApps.isAppInstalled(packageName);
      if (isInstalled == true) {
        final started = await InstalledApps.startApp(packageName);
        if (started == true) {
          return LaunchAttemptResult(
            launched: true,
            packageName: packageName,
            message: 'Opening $featureLabel...',
          );
        }
      }
    }

    return LaunchAttemptResult(
      launched: false,
      message:
          '$featureLabel not found (checked ${candidates.take(2).join(", ")})',
    );
  }

  /// Launches a specific package by exact package name.
  Future<LaunchAttemptResult> launchPackage(
    String packageName, {
    String? appName,
  }) async {
    final label = appName ?? packageName;
    if (!isAndroidDevice) {
      return LaunchAttemptResult(
        launched: false,
        packageName: packageName,
        message: 'Preview Mode: Would open $label ($packageName) on Android',
      );
    }

    final started = await InstalledApps.startApp(packageName);
    if (started == true) {
      return LaunchAttemptResult(
        launched: true,
        packageName: packageName,
        message: 'Launching $label...',
      );
    }

    return LaunchAttemptResult(
      launched: false,
      packageName: packageName,
      message: 'Unable to launch $label ($packageName)',
    );
  }

  /// Loads all launchable apps on Android (including TS10 system apps with a
  /// launcher intent), sorted alphabetically. On desktop/web, returns a
  /// curated TS10 head-unit preview list so the App Drawer is fully testable.
  Future<List<LauncherAppEntry>> loadInstalledApps() async {
    if (!isAndroidDevice) {
      return _previewApps();
    }

    final apps = await InstalledApps.getInstalledApps(
      excludeSystemApps: false,
      excludeNonLaunchableApps: true,
      withIcon: true,
      detectPlatformType: false,
    );

    final filtered = apps
        .where((app) => app.packageName != 'com.aveo.launcher.aveo_ts10_launcher')
        .map(
          (app) => LauncherAppEntry(
            name: app.name,
            packageName: app.packageName,
            iconBytes: app.icon,
            isSystemApp: app.isSystemApp,
          ),
        )
        .toList()
      ..sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );

    return filtered;
  }

  List<LauncherAppEntry> _previewApps() {
    const items = <LauncherAppEntry>[
      LauncherAppEntry(
        name: 'Aux In',
        packageName: 'com.tw.aux',
        fallbackIcon: Icons.settings_input_component_rounded,
        accentColor: Color(0xFF7E57C2),
        isSystemApp: true,
      ),
      LauncherAppEntry(
        name: 'Bluetooth Phone',
        packageName: 'com.tw.bt',
        fallbackIcon: Icons.bluetooth_audio_rounded,
        accentColor: Color(0xFF00D2FF),
        isSystemApp: true,
      ),
      LauncherAppEntry(
        name: 'Car Info (Aveo)',
        packageName: 'com.tw.carinfo',
        fallbackIcon: Icons.directions_car_filled_rounded,
        accentColor: Color(0xFFFF8C00),
        isSystemApp: true,
      ),
      LauncherAppEntry(
        name: 'Chrome',
        packageName: 'com.android.chrome',
        fallbackIcon: Icons.public_rounded,
        accentColor: Color(0xFF4285F4),
      ),
      LauncherAppEntry(
        name: 'DSP Equalizer',
        packageName: 'com.tw.eq',
        fallbackIcon: Icons.graphic_eq_rounded,
        accentColor: Color(0xFF00E676),
        isSystemApp: true,
      ),
      LauncherAppEntry(
        name: 'File Manager',
        packageName: 'com.android.documentsui',
        fallbackIcon: Icons.folder_rounded,
        accentColor: Color(0xFFFFB300),
        isSystemApp: true,
      ),
      LauncherAppEntry(
        name: 'FM Radio',
        packageName: 'com.tw.radio',
        fallbackIcon: Icons.radio_rounded,
        accentColor: Color(0xFFFF7043),
        isSystemApp: true,
      ),
      LauncherAppEntry(
        name: 'Google Maps',
        packageName: 'com.google.android.apps.maps',
        fallbackIcon: Icons.map_rounded,
        accentColor: Color(0xFF34A853),
      ),
      LauncherAppEntry(
        name: 'Play Store',
        packageName: 'com.android.vending',
        fallbackIcon: Icons.shop_rounded,
        accentColor: Color(0xFF26C6DA),
      ),
      LauncherAppEntry(
        name: 'Spotify',
        packageName: 'com.spotify.music',
        fallbackIcon: Icons.music_note_rounded,
        accentColor: Color(0xFF1DB954),
      ),
      LauncherAppEntry(
        name: 'System Settings',
        packageName: 'com.android.settings',
        fallbackIcon: Icons.settings_rounded,
        accentColor: Color(0xFF90A4AE),
        isSystemApp: true,
      ),
      LauncherAppEntry(
        name: 'Torque OBD2',
        packageName: 'org.prowl.torque',
        fallbackIcon: Icons.speed_rounded,
        accentColor: Color(0xFFEF5350),
      ),
      LauncherAppEntry(
        name: 'Waze',
        packageName: 'com.waze',
        fallbackIcon: Icons.navigation_rounded,
        accentColor: Color(0xFF33CCFF),
      ),
      LauncherAppEntry(
        name: 'YouTube',
        packageName: 'com.google.android.youtube',
        fallbackIcon: Icons.play_circle_fill_rounded,
        accentColor: Color(0xFFFF0000),
      ),
      LauncherAppEntry(
        name: 'YouTube Music',
        packageName: 'com.google.android.apps.youtube.music',
        fallbackIcon: Icons.headphones_rounded,
        accentColor: Color(0xFFFF3D00),
      ),
    ];
    return items;
  }
}
