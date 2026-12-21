import 'dart:async';
import 'dart:math' as math;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../services/ts10_launcher_service.dart';
import '../theme/launcher_theme.dart';

enum DockDestination { home, navigation, radio, bluetooth, apps, settings }

enum GpsSignalState { locked, searching, simulated, unavailable }

class MediaTrack {
  const MediaTrack({
    required this.title,
    required this.artist,
    required this.source,
    required this.elapsedLabel,
    required this.durationLabel,
    required this.progress,
    required this.artPrimary,
    required this.artSecondary,
  });

  final String title;
  final String artist;
  final String source;
  final String elapsedLabel;
  final String durationLabel;
  final double progress;
  final Color artPrimary;
  final Color artSecondary;
}

class LauncherController extends ChangeNotifier {
  LauncherController({Ts10LauncherService? launcherService})
      : _launcherService = launcherService ?? Ts10LauncherService();

  final Ts10LauncherService _launcherService;

  LauncherThemePreset _themePreset = LauncherThemePreset.cyberCyan;
  DockDestination _activeDock = DockDestination.home;

  DateTime _now = DateTime.now();
  Timer? _clockTimer;

  LatLng _currentLocation = const LatLng(30.0444, 31.2357);
  double _headingDegrees = 18;
  double _realSpeedKmh = 0;
  GpsSignalState _gpsState = GpsSignalState.searching;
  StreamSubscription<Position>? _positionSub;

  bool _wifiConnected = true;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  bool _isSimActive = false;
  bool _isSimPanelExpanded = false;
  double _simSpeedKmh = 72.0;
  Timer? _simDriveTimer;
  double _simAngle = 0;

  bool _isPlaying = true;
  int _trackIndex = 0;
  double _manualProgress = 0.48;
  final List<MediaTrack> _tracks = const [
    MediaTrack(
      title: 'Cairo Drive - Chill Mix',
      artist: 'Aveo Cockpit Audio • BT / DSP',
      source: 'BT AUDIO',
      elapsedLabel: '02:14',
      durationLabel: '04:32',
      progress: 0.48,
      artPrimary: Color(0xFFFF8C42),
      artSecondary: Color(0xFF1D4E89),
    ),
    MediaTrack(
      title: 'Midnight Nile Cruise',
      artist: 'Nile FM 104.2 • Stereo',
      source: 'TS10 RADIO',
      elapsedLabel: '01:45',
      durationLabel: '03:50',
      progress: 0.45,
      artPrimary: Color(0xFF00E5FF),
      artSecondary: Color(0xFF1E293B),
    ),
    MediaTrack(
      title: 'Neon Horizon',
      artist: 'UIS7862 Pure Hi-Fi',
      source: 'SPOTIFY',
      elapsedLabel: '03:05',
      durationLabel: '04:10',
      progress: 0.74,
      artPrimary: Color(0xFF1DB954),
      artSecondary: Color(0xFF132A2E),
    ),
  ];

  List<LauncherAppEntry> _apps = const [];
  bool _isLoadingApps = false;

  String? _toastMessage;
  Timer? _toastTimer;

  LauncherThemePreset get themePreset => _themePreset;
  Color get accentColor => _themePreset.primary;
  Color get secondaryAccent => _themePreset.secondary;
  DockDestination get activeDock => _activeDock;

  DateTime get now => _now;
  LatLng get currentLocation => _currentLocation;
  double get headingDegrees => _headingDegrees;
  double get displaySpeedKmh => _isSimActive ? _simSpeedKmh : _realSpeedKmh;
  GpsSignalState get gpsState =>
      _isSimActive ? GpsSignalState.simulated : _gpsState;
  bool get wifiConnected => _wifiConnected;

  bool get isSimActive => _isSimActive;
  bool get isSimPanelExpanded => _isSimPanelExpanded;
  double get simSpeedKmh => _simSpeedKmh;

  bool get isPlaying => _isPlaying;
  MediaTrack get currentTrack => _tracks[_trackIndex];
  double get trackProgress => _manualProgress;

  List<LauncherAppEntry> get apps => _apps;
  bool get isLoadingApps => _isLoadingApps;
  String? get toastMessage => _toastMessage;

  Future<void> initialize() async {
    _startClock();
    _initConnectivity();
    _initGps();
    unawaited(refreshApps());
  }

  void _startClock() {
    _now = DateTime.now();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      final updated = DateTime.now();
      if (updated.minute != _now.minute || updated.hour != _now.hour) {
        _now = updated;
        notifyListeners();
      } else {
        _now = updated;
      }
    });
  }

  Future<void> _initConnectivity() async {
    try {
      final results = await Connectivity().checkConnectivity();
      _updateConnectivity(results);
      _connectivitySub = Connectivity().onConnectivityChanged.listen(
            _updateConnectivity,
            onError: (_) {},
          );
    } catch (_) {
      _wifiConnected = !kIsWeb;
      notifyListeners();
    }
  }

  void _updateConnectivity(List<ConnectivityResult> results) {
    final hasNetwork = results.contains(ConnectivityResult.wifi) ||
        results.contains(ConnectivityResult.ethernet) ||
        results.contains(ConnectivityResult.mobile);
    if (_wifiConnected != hasNetwork) {
      _wifiConnected = hasNetwork;
      notifyListeners();
    }
  }

  Future<void> _initGps() async {
    if (!Ts10LauncherService.isAndroidDevice) {
      _gpsState = GpsSignalState.unavailable;
      notifyListeners();
      return;
    }

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _gpsState = GpsSignalState.unavailable;
        notifyListeners();
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _gpsState = GpsSignalState.unavailable;
        notifyListeners();
        return;
      }

      final lastKnown = await Geolocator.getLastKnownPosition();
      if (lastKnown != null) {
        _applyPosition(lastKnown);
      }

      const settings = LocationSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 2,
      );

      _positionSub = Geolocator.getPositionStream(locationSettings: settings)
          .listen(
        _applyPosition,
        onError: (_) {
          _gpsState = GpsSignalState.unavailable;
          notifyListeners();
        },
      );
    } catch (_) {
      _gpsState = GpsSignalState.unavailable;
      notifyListeners();
    }
  }

  void _applyPosition(Position pos) {
    _currentLocation = LatLng(pos.latitude, pos.longitude);
    if (pos.heading.isFinite && pos.heading >= 0) {
      _headingDegrees = pos.heading;
    }
    final rawSpeed = pos.speed.isFinite && pos.speed > 0 ? pos.speed * 3.6 : 0.0;
    _realSpeedKmh = rawSpeed.clamp(0.0, 220.0);
    _gpsState = GpsSignalState.locked;
    notifyListeners();
  }

  void cycleTheme() {
    _themePreset = _themePreset.next();
    showToast('Theme: ${_themePreset.label}');
    notifyListeners();
  }

  void selectHome() {
    _activeDock = DockDestination.home;
    notifyListeners();
  }

  Future<void> openNavigation() async {
    _activeDock = DockDestination.navigation;
    notifyListeners();
    final res = await _launcherService.launchFirstAvailable(
      featureLabel: 'Google Maps',
      candidates: Ts10LauncherService.navigationPackages,
      webFallbackUri: Uri.parse('https://maps.google.com'),
    );
    showToast(res.message);
  }

  Future<void> openRadio() async {
    _activeDock = DockDestination.radio;
    notifyListeners();
    final res = await _launcherService.launchFirstAvailable(
      featureLabel: 'TS10 FM Radio',
      candidates: Ts10LauncherService.radioPackages,
    );
    showToast(res.message);
  }

  Future<void> openBluetooth() async {
    _activeDock = DockDestination.bluetooth;
    notifyListeners();
    final res = await _launcherService.launchFirstAvailable(
      featureLabel: 'Bluetooth Phone',
      candidates: Ts10LauncherService.bluetoothPackages,
    );
    showToast(res.message);
  }

  Future<void> openYouTube() async {
    final res = await _launcherService.launchFirstAvailable(
      featureLabel: 'YouTube',
      candidates: Ts10LauncherService.youtubePackages,
      webFallbackUri: Uri.parse('https://www.youtube.com'),
    );
    showToast(res.message);
  }

  Future<void> openSpotify() async {
    final res = await _launcherService.launchFirstAvailable(
      featureLabel: 'Spotify',
      candidates: const ['com.spotify.music'],
      webFallbackUri: Uri.parse('https://open.spotify.com'),
    );
    showToast(res.message);
  }

  Future<void> openSystemSettings() async {
    _activeDock = DockDestination.settings;
    notifyListeners();
    final res = await _launcherService.launchFirstAvailable(
      featureLabel: 'System Settings',
      candidates: Ts10LauncherService.settingsPackages,
    );
    showToast(res.message);
  }

  Future<void> refreshApps() async {
    _isLoadingApps = true;
    notifyListeners();
    try {
      _apps = await _launcherService.loadInstalledApps();
    } finally {
      _isLoadingApps = false;
      notifyListeners();
    }
  }

  Future<void> launchApp(LauncherAppEntry app) async {
    final res = await _launcherService.launchPackage(
      app.packageName,
      appName: app.name,
    );
    showToast(res.message);
  }

  void togglePlayPause() {
    _isPlaying = !_isPlaying;
    notifyListeners();
  }

  void setTrackProgress(double value) {
    _manualProgress = value.clamp(0.0, 1.0);
    notifyListeners();
  }

  void nextTrack() {
    _trackIndex = (_trackIndex + 1) % _tracks.length;
    _manualProgress = _tracks[_trackIndex].progress;
    _isPlaying = true;
    notifyListeners();
  }

  void previousTrack() {
    _trackIndex = (_trackIndex - 1 + _tracks.length) % _tracks.length;
    _manualProgress = _tracks[_trackIndex].progress;
    _isPlaying = true;
    notifyListeners();
  }

  void toggleSimMode() {
    _isSimActive = !_isSimActive;
    _isSimPanelExpanded = _isSimActive;
    if (_isSimActive) {
      _startSimMapDrift();
      showToast('Test Sim Active • Drag slider to test speed & lights');
    } else {
      _stopSimMapDrift();
      showToast('Test Sim Off • Live telemetry restored');
    }
    notifyListeners();
  }

  void toggleSimPanelExpanded() {
    if (!_isSimActive) {
      _isSimActive = true;
      _isSimPanelExpanded = true;
      _startSimMapDrift();
    } else {
      _isSimPanelExpanded = !_isSimPanelExpanded;
    }
    notifyListeners();
  }

  void setSimSpeed(double kmh) {
    _simSpeedKmh = kmh.clamp(0.0, 160.0);
    if (!_isSimActive) {
      _isSimActive = true;
      _startSimMapDrift();
    }
    notifyListeners();
  }

  void _startSimMapDrift() {
    _simDriveTimer?.cancel();
    _simDriveTimer = Timer.periodic(const Duration(milliseconds: 800), (_) {
      if (!_isSimActive || _simSpeedKmh <= 1) return;
      final step = (_simSpeedKmh / 160.0) * 0.00025;
      _simAngle = (_simAngle + 0.06) % (math.pi * 2);
      final dLat = math.cos(_simAngle) * step;
      final dLng = math.sin(_simAngle) * step;
      _currentLocation = LatLng(
        _currentLocation.latitude + dLat,
        _currentLocation.longitude + dLng,
      );
      _headingDegrees = ((_simAngle * 180 / math.pi) + 90) % 360;
      notifyListeners();
    });
  }

  void _stopSimMapDrift() {
    _simDriveTimer?.cancel();
    _simDriveTimer = null;
  }

  void showToast(String message) {
    _toastTimer?.cancel();
    _toastMessage = message;
    notifyListeners();
    _toastTimer = Timer(const Duration(milliseconds: 2800), () {
      _toastMessage = null;
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _simDriveTimer?.cancel();
    _toastTimer?.cancel();
    _positionSub?.cancel();
    _connectivitySub?.cancel();
    super.dispose();
  }
}
