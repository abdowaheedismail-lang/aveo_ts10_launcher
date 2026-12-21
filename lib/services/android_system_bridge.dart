import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:android_intent_plus/android_intent.dart';

class CarShortcutApp {
  final String id;
  final String name;
  final String androidPackage;
  final String webFallback;

  const CarShortcutApp({
    required this.id,
    required this.name,
    required this.androidPackage,
    required this.webFallback,
  });
}

class AndroidSystemBridge {
  static bool get isAndroid => !kIsWeb && Platform.isAndroid;
  static const MethodChannel _mediaChannel =
      MethodChannel('com.aveo.launcher/media_control');

  static const List<CarShortcutApp> availableApps = [
    CarShortcutApp(
      id: 'maps',
      name: 'Google Maps',
      androidPackage: 'com.google.android.apps.maps',
      webFallback: 'https://maps.google.com',
    ),
    CarShortcutApp(
      id: 'carplay',
      name: 'CarPlay / AA',
      androidPackage: 'com.zjinnova.zlink',
      webFallback: '',
    ),
    CarShortcutApp(
      id: 'anghami',
      name: 'Anghami',
      androidPackage: 'com.anghami',
      webFallback: 'https://play.anghami.com',
    ),
    CarShortcutApp(
      id: 'youtube',
      name: 'YouTube',
      androidPackage: 'com.google.android.youtube',
      webFallback: 'https://www.youtube.com',
    ),
    CarShortcutApp(
      id: 'radio',
      name: 'FM Radio',
      androidPackage: 'com.tw.radio',
      webFallback: 'https://radio.garden',
    ),
    CarShortcutApp(
      id: 'spotify',
      name: 'Spotify',
      androidPackage: 'com.spotify.music',
      webFallback: 'https://open.spotify.com',
    ),
    CarShortcutApp(
      id: 'soundcloud',
      name: 'SoundCloud',
      androidPackage: 'com.soundcloud.android',
      webFallback: 'https://soundcloud.com',
    ),
  ];

  static CarShortcutApp getAppById(String id) {
    return availableApps.firstWhere(
      (a) => a.id == id,
      orElse: () => availableApps.first,
    );
  }

  static Future<Map<String, dynamic>?> getRealMediaState() async {
    if (!isAndroid) return null;
    try {
      final res = await _mediaChannel.invokeMethod('getMediaState');
      if (res is Map) {
        return Map<String, dynamic>.from(res);
      }
    } catch (_) {}
    return null;
  }

  static Future<void> openNotificationAccessSettings() async {
    if (!isAndroid) return;
    try {
      await _mediaChannel.invokeMethod('openNotificationAccess');
    } catch (_) {}
  }

  static Future<void> openAppDetailsSettings() async {
    if (!isAndroid) return;
    try {
      await _mediaChannel.invokeMethod('openAppInfo');
    } catch (_) {}
  }

  static Future<void> sendMediaPlayPause() async {
    if (!isAndroid) return;
    try {
      await _mediaChannel.invokeMethod('playPause');
    } catch (_) {}
  }

  static Future<void> sendMediaNext() async {
    if (!isAndroid) return;
    try {
      await _mediaChannel.invokeMethod('next');
    } catch (_) {}
  }

  static Future<void> sendMediaPrevious() async {
    if (!isAndroid) return;
    try {
      await _mediaChannel.invokeMethod('previous');
    } catch (_) {}
  }

  static Future<void> launchShortcut(CarShortcutApp app) async {
    if (app.id == 'maps') {
      await openNavigation();
      return;
    }
    if (app.id == 'radio') {
      await openRadio();
      return;
    }
    if (app.id == 'carplay') {
      await openBluetoothAndCarPlay();
      return;
    }
    await openAppPackage(app.androidPackage, app.webFallback);
  }

  static Future<void> openDateTimeSettings() async {
    if (isAndroid) {
      try {
        const intent = AndroidIntent(action: 'android.settings.DATE_SETTINGS');
        await intent.launch();
      } catch (_) {
        await openSystemSettings();
      }
    }
  }

  static Future<void> openDefaultLauncherSettings() async {
    if (isAndroid) {
      try {
        const intent = AndroidIntent(action: 'android.settings.HOME_SETTINGS');
        await intent.launch();
      } catch (_) {
        await openSystemSettings();
      }
    }
  }

  static Future<bool> openBluetoothAndCarPlay() async {
    if (!isAndroid) return false;
    const knownCarPlayPackages = [
      'com.zjinnova.zlink',
      'com.zjinnova.zlink5',
      'com.tlink.carplay',
      'com.carletter.car',
      'cn.manstep.phonemirrorBox',
      'com.suding.speedplay',
    ];
    for (final pkg in knownCarPlayPackages) {
      if (await _tryLaunchPackage(pkg)) return true;
    }
    try {
      final installed = await InstalledApps.getInstalledApps(
        excludeSystemApps: false,
        excludeNonLaunchableApps: true,
        withIcon: false,
        detectPlatformType: false,
      );
      for (final app in installed) {
        final p = app.packageName.toLowerCase();
        final n = app.name.toLowerCase();
        if (p.contains('zlink') ||
            p.contains('tlink') ||
            p.contains('carplay') ||
            p.contains('speedplay') ||
            n.contains('zlink') ||
            n.contains('tlink') ||
            n.contains('carplay')) {
          if (await _tryLaunchPackage(app.packageName)) return true;
        }
      }
    } catch (_) {}
    return await openBluetoothApp();
  }

  static Future<bool> openBluetoothApp() async {
    if (!isAndroid) return false;
    const btPackages = [
      'com.tw.bt',
      'com.ts.bt',
      'com.syu.bt',
      'com.tw.btmusic',
      'com.syu.btav',
      'com.qf.bt',
    ];
    for (final pkg in btPackages) {
      if (await _tryLaunchPackage(pkg)) return true;
    }
    try {
      const intent = AndroidIntent(action: 'android.settings.BLUETOOTH_SETTINGS');
      await intent.launch();
      return true;
    } catch (_) {}
    return false;
  }

  static Future<void> openPhoneDialer() async {
    if (!isAndroid) return;
    const phonePackages = [
      'com.google.android.dialer',
      'com.google.android.contacts',
      'com.android.contacts',
      'com.android.dialer',
      'com.tw.bt',
      'com.ts.bt',
      'com.syu.bt',
    ];
    for (final pkg in phonePackages) {
      try {
        final installed = await InstalledApps.isAppInstalled(pkg);
        if (installed == true) {
          await InstalledApps.startApp(pkg);
          return;
        }
      } catch (_) {}
    }
    try {
      const intent = AndroidIntent(action: 'android.intent.action.DIAL');
      await intent.launch();
    } catch (_) {
      await openBluetoothApp();
    }
  }

  static Future<void> openWifiSettings() async {
    if (!isAndroid) return;
    try {
      const intent = AndroidIntent(action: 'android.settings.WIFI_SETTINGS');
      await intent.launch();
      return;
    } catch (_) {}
    await openSystemSettings();
  }

  static Future<void> openSystemSettings() async {
    if (!isAndroid) return;
    try {
      const intent = AndroidIntent(
        action: 'android.settings.SETTINGS',
        package: 'com.android.settings',
      );
      await intent.launch();
      return;
    } catch (_) {}

    const settingsPkgs = [
      'com.android.settings',
      'com.tw.carsettings',
      'com.ts.carsettings',
    ];
    for (final pkg in settingsPkgs) {
      if (await _tryLaunchPackage(pkg)) return;
    }
  }

  static Future<void> openNavigation() async {
    if (isAndroid) {
      if (await _tryLaunchPackage('com.google.android.apps.maps')) return;
      const navFallbacks = ['com.waze', 'com.here.app.maps', 'com.sygic.aura'];
      for (final pkg in navFallbacks) {
        if (await _tryLaunchPackage(pkg)) return;
      }
    }
    final webMaps = Uri.parse('https://maps.google.com');
    await launchUrl(webMaps, mode: LaunchMode.externalApplication);
  }

  static Future<void> openAppPackage(String packageName, String fallbackUrl) async {
    if (isAndroid) {
      if (await _tryLaunchPackage(packageName)) return;
    }
    if (fallbackUrl.isNotEmpty) {
      final uri = Uri.parse(fallbackUrl);
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  static Future<bool> openRadio() async {
    if (!isAndroid) return false;
    const radioPackages = [
      'com.tw.radio',
      'com.ts.radio',
      'com.syu.radio',
      'com.qf.radio',
      'com.android.fmradio',
    ];
    for (final pkg in radioPackages) {
      if (await _tryLaunchPackage(pkg)) return true;
    }
    try {
      final installed = await InstalledApps.getInstalledApps(
        excludeSystemApps: false,
        excludeNonLaunchableApps: true,
        withIcon: false,
        detectPlatformType: false,
      );
      for (final app in installed) {
        final p = app.packageName.toLowerCase();
        final n = app.name.toLowerCase();
        if (p.contains('radio') || n == 'radio' || n == 'fm radio' || n == 'الراديو') {
          if (await _tryLaunchPackage(app.packageName)) return true;
        }
      }
    } catch (_) {}
    return false;
  }

  static Future<List<AppInfo>> getAllInstalledApps() async {
    if (!isAndroid) return [];
    try {
      final apps = await InstalledApps.getInstalledApps(
        excludeSystemApps: false,
        excludeNonLaunchableApps: true,
        withIcon: true,
        detectPlatformType: false,
      );
      final filtered = apps
          .where((a) => a.packageName != 'com.aveo.launcher.aveo_ts10_launcher')
          .toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      return filtered;
    } catch (_) {
      return [];
    }
  }

  static final Map<String, Uint8List?> _iconCache = {};

  static Future<Uint8List?> getAppRealIcon(String packageName) async {
    if (!isAndroid || packageName.isEmpty) return null;
    if (_iconCache.containsKey(packageName)) return _iconCache[packageName];
    try {
      final info = await InstalledApps.getAppInfo(packageName);
      _iconCache[packageName] = info?.icon;
      return info?.icon;
    } catch (_) {
      _iconCache[packageName] = null;
      return null;
    }
  }

  static Future<bool> launchAnyPackage(String packageName) async {
    return await _tryLaunchPackage(packageName);
  }

  static Future<bool> _tryLaunchPackage(String packageName) async {
    try {
      final isInstalled = await InstalledApps.isAppInstalled(packageName);
      if (isInstalled == true) {
        final started = await InstalledApps.startApp(packageName);
        if (started == true) return true;
      }
    } catch (_) {}

    try {
      final intent = AndroidIntent(
        action: 'android.intent.action.MAIN',
        package: packageName,
      );
      await intent.launch();
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> openNotificationListenerSettings() async {
    try {
      await _mediaChannel.invokeMethod('openNotificationListenerSettings');
    } catch (_) {
      try {
        // removed wifi fallback
      } catch (_) {}
    }
  }
}






