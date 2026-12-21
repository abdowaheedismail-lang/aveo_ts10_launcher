import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/android_system_bridge.dart';
import '../theme/app_theme.dart';

class TelemetryProvider extends ChangeNotifier {
  double speedKmh = 0.0;
  double rpm = 850.0;
  String gear = 'P';
  int odometerKm = 124580;
  Position? _lastGpsPos;
  double _smartMetersAccum = 0.0;
  DateTime? _lastObdSampleAt;
  double obdSpeedKmh = 0.0;
  double gpsSpeedKmh = 0.0;
  String activeSpeedSource = 'GPS';
  double coolantTemp = 88.0;
  double batteryVolts = 14.1;
  String currentStreet = 'Giza • Searching GPS...';

  LatLng currentLatLng = const LatLng(30.0074, 31.1865);
  double heading = 0.0;

  bool obdConnected = false;
  double engineLoad = 0.0;
  double throttlePos = 0.0;
  double intakeAirTemp = 25.0;
  String obdStatusText = 'Disconnected';
  bool gpsActive = false;
  bool wifiConnected = true;
  String networkType = 'Wi-Fi';
  String weatherTempText = '--°';
  int weatherCode = 0;
  DateTime? _lastWeatherFetch;
  DateTime? _sunriseTime;
  DateTime? _sunsetTime;

  bool isPlaying = false;
  double trackProgress = 0.0;
  String activeMediaApp = 'Media';
  String activeTrackTitle = 'Ready to Play';
  String activeTrackArtist = 'Tap Play or Enable Media Sync';
  String elapsedText = '00:00';
  String durationText = '00:00';

  double roadOffset = 0.0;
  double cloudOffset = 0.0;
  int ambientIndex = 0;

  List<String> dockShortcutIds = ['maps', 'carplay', 'anghami', 'radio'];
  String preferredMediaId = 'anghami';

  bool isArabic = false;
  bool _isDaytime = true;
  bool headlightsOn = false;
  bool _physicalHeadlightsOn = false;
  bool _manualHeadlightsOverride = false;

  Timer? _loopTimer;
  Timer? _mediaSyncTimer;
  Timer? _solarCheckTimer;
  StreamSubscription<Position>? _gpsSub;
  StreamSubscription<List<ConnectivityResult>>? _connSub;
  StreamSubscription<dynamic>? _illSub;

  static const EventChannel _illChannel = EventChannel('aveo_ts10/headlights');
  static const EventChannel _obdChannel = EventChannel('aveo_ts10/obd');
  StreamSubscription? _obdSub;

  bool get isDaytime => _isDaytime;
  AmbientPreset get ambient => AppColors.presets[ambientIndex];
  CarShortcutApp get preferredMediaApp =>
      AndroidSystemBridge.getAppById(preferredMediaId);

  TelemetryProvider() {
    _applySolarDayNight();
    _loadSavedPrefs();
    _initConnectivityWatcher();
    _fetchLiveWeather(force: true);
    _initGpsSpeedStream();
    _initMediaSyncWatcher();
    _initHardwareIllListener();

    _solarCheckTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      final beforeDay = _isDaytime;
      final beforeLights = headlightsOn;
      _applySolarDayNight();
      if (beforeDay != _isDaytime || beforeLights != headlightsOn) {
        notifyListeners();
      }
    });

    if (kIsWeb) {
      speedKmh = 68.0;
      rpm = 2250.0;
      gear = 'D';
      gpsActive = true;
      currentStreet = isArabic ? 'الهرم، الجيزة • GPS مباشر' : 'Al Haram, Giza • Live GPS';
    }

    _loopTimer = Timer.periodic(const Duration(milliseconds: 35), (_) {
      bool changed = false;
      if (speedKmh > 0.5 || kIsWeb) {
        final effectiveSpeed = speedKmh < 15 ? (speedKmh * 2.5) : speedKmh;
        roadOffset = (roadOffset + (effectiveSpeed * 0.0045)) % 1.0;
        changed = true;
      }
      cloudOffset = (cloudOffset + 0.0005) % 1.0;
      if (changed) notifyListeners();
    });
  }

  void _initHardwareIllListener() {
    if (kIsWeb) return;
    _obdSub?.cancel();
    _obdSub = null;
    _illSub?.cancel();
    _illSub = _illChannel.receiveBroadcastStream().listen(
      (dynamic event) {
        if (event is bool) {
          _physicalHeadlightsOn = event;
          headlightsOn = event;
          notifyListeners();
        }
      },
      onError: (_) {},
    );
  }

  void _applySolarDayNight() {
    final now = DateTime.now();
    if (_sunriseTime != null && _sunsetTime != null) {
      _isDaytime = now.isAfter(_sunriseTime!) && now.isBefore(_sunsetTime!);
    } else {
      // توقيت تقريبي لمصر لحين سحب الشروق والغروب الفعلي من الإنترنت
      final minutesNow = now.hour * 60 + now.minute;
      _isDaytime = minutesNow >= (6 * 60 + 35) && minutesNow < (17 * 60 + 0);
    }
    if (!_manualHeadlightsOverride) { headlightsOn = _physicalHeadlightsOn; }
  }

  void toggleHeadlights() {
    _manualHeadlightsOverride = true;
    headlightsOn = !headlightsOn;
    notifyListeners();
  }

  String _formatMs(int ms) {
    if (ms <= 0) return '00:00';
    final totalSec = ms ~/ 1000;
    final m = (totalSec ~/ 60).toString().padLeft(2, '0');
    final s = (totalSec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _initMediaSyncWatcher() {
    _mediaSyncTimer = Timer.periodic(const Duration(milliseconds: 650), (_) async {
      final state = await AndroidSystemBridge.getRealMediaState();
      if (state != null) {
        activeMediaApp = (state['app'] ?? 'Media').toString();
        activeTrackTitle = (state['title'] ?? activeMediaApp).toString();
        activeTrackArtist = (state['artist'] ?? '').toString();
        isPlaying = state['isPlaying'] == true;
        final pos = (state['positionMs'] as num?)?.toInt() ?? 0;
        final dur = (state['durationMs'] as num?)?.toInt() ?? 0;
        elapsedText = _formatMs(pos);
        durationText = _formatMs(dur);
        trackProgress = dur > 0 ? (pos / dur).clamp(0.0, 1.0) : 0.0;
        notifyListeners();
      }
    });
  }

  Future<void> _initConnectivityWatcher() async {
    try {
      final initial = await Connectivity().checkConnectivity();
      _applyConnectivity(initial);
      _connSub = Connectivity().onConnectivityChanged.listen(
        _applyConnectivity,
        onError: (_) {},
      );
    } catch (_) {}
  }

  void _applyConnectivity(List<ConnectivityResult> results) {
    if (results.contains(ConnectivityResult.wifi) ||
        results.contains(ConnectivityResult.ethernet)) {
      wifiConnected = true;
      networkType = 'Wi-Fi';
    } else if (results.contains(ConnectivityResult.mobile)) {
      wifiConnected = true;
      networkType = '4G';
    } else {
      wifiConnected = false;
      networkType = 'Offline';
    }
    if (wifiConnected) {
      _fetchLiveWeather(force: false);
    }
    notifyListeners();
  }

  Future<void> _fetchLiveWeather({bool force = false}) async {
    if (!force &&
        _lastWeatherFetch != null &&
        DateTime.now().difference(_lastWeatherFetch!).inMinutes < 15) {
      return;
    }
    try {
      final lat = currentLatLng.latitude.toStringAsFixed(4);
      final lon = currentLatLng.longitude.toStringAsFixed(4);
      final uri = Uri.parse(
        'https://api.open-meteo.com/v1/forecast?latitude=$lat&longitude=$lon&current_weather=true&daily=sunrise,sunset&timezone=auto',
      );
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
      final req = await client.getUrl(uri);
      final res = await req.close();
      if (res.statusCode == 200) {
        final body = await res.transform(utf8.decoder).join();
        final data = jsonDecode(body) as Map<String, dynamic>;

        final current = data['current_weather'] as Map<String, dynamic>?;
        if (current != null) {
          final temp = (current['temperature'] as num?)?.round();
          weatherCode = (current['weathercode'] as num?)?.toInt() ?? 0;
          if (temp != null) {
            weatherTempText = '$temp°C';
          }
        }

        final daily = data['daily'];
        if (daily is Map) {
          final srList = daily['sunrise'];
          final ssList = daily['sunset'];
          if (srList is List && srList.isNotEmpty) {
            _sunriseTime = DateTime.tryParse(srList.first.toString());
          }
          if (ssList is List && ssList.isNotEmpty) {
            _sunsetTime = DateTime.tryParse(ssList.first.toString());
          }
          _applySolarDayNight();
        }

        _lastWeatherFetch = DateTime.now();
        notifyListeners();
      }
      client.close();
    } catch (_) {}
  }

  Future<void> requestAllPermissions() async {
    if (kIsWeb) return;
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      await _initGpsSpeedStream();
    } catch (_) {}
  }

  Future<void> _initGpsSpeedStream() async {
    if (kIsWeb) return;
    try {
      await _gpsSub?.cancel();
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        gpsActive = false;
        currentStreet = 'GPS Disabled • Enable Location';
        notifyListeners();
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        gpsActive = false;
        currentStreet = 'Location Permission Needed';
        notifyListeners();
        return;
      }

      final lastPos = await Geolocator.getLastKnownPosition();
      if (lastPos != null) {
        _onGpsPosition(lastPos);
      }

      final LocationSettings settings = AndroidSystemBridge.isAndroid
          ? AndroidSettings(
              accuracy: LocationAccuracy.bestForNavigation,
              distanceFilter: 0,
              intervalDuration: const Duration(milliseconds: 500),
              forceLocationManager: false,
            )
          : const LocationSettings(
              accuracy: LocationAccuracy.bestForNavigation,
              distanceFilter: 0,
            );

      _gpsSub = Geolocator.getPositionStream(locationSettings: settings).listen(
        _onGpsPosition,
        onError: (_) {
          gpsActive = false;
          notifyListeners();
        },
      );
    } catch (_) {}
  }

  void _onGpsPosition(Position pos) {
    gpsActive = true;
    currentLatLng = LatLng(pos.latitude, pos.longitude);
    if (pos.heading.isFinite && pos.heading >= 0) {
      heading = pos.heading;
    }

    if (_sunriseTime == null || _sunsetTime == null) {
      _fetchLiveWeather(force: true);
    }

    if (!obdConnected) {
      gpsSpeedKmh = (pos.speed * 3.6).clamp(0.0, 220.0);
        if (!obdConnected) {
          speedKmh = gpsSpeedKmh;
          activeSpeedSource = 'GPS';
        }
      if (_lastGpsPos != null) {
        final dist = Geolocator.distanceBetween(
          _lastGpsPos!.latitude,
          _lastGpsPos!.longitude,
          pos.latitude,
          pos.longitude,
        );
        if (dist > 3 && dist < 500) {
          if (!obdConnected) { _accumulateSmartMeters(dist); }
          
        }
      }
      _lastGpsPos = pos;

      if (speedKmh == 0) {
        rpm = 850.0;
        gear = 'P';
      } else {
        gear = 'D';
        rpm = (1100 + (speedKmh * 22)).clamp(900.0, 5500.0);
      }
      final acc = pos.accuracy.isFinite ? '±${pos.accuracy.toInt()}m' : '';
      currentStreet =
          'GPS $acc • ${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(4)}';
      notifyListeners();
    }
  }

  Future<void> _loadSavedPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final savedDock = prefs.getStringList('dock_shortcuts');
    if (savedDock != null && savedDock.length == 4) {
      dockShortcutIds = savedDock;
    }
    preferredMediaId = prefs.getString('preferred_media') ?? 'anghami';
    odometerKm = prefs.getInt('odometer_km') ?? 124580;
    isArabic = prefs.getBool('is_arabic') ?? false;
    notifyListeners();
  }

  Future<void> replaceDockShortcut(int slotIndex, String newAppId) async {
    if (slotIndex >= 0 && slotIndex < dockShortcutIds.length) {
      dockShortcutIds[slotIndex] = newAppId;
      if (newAppId == 'anghami' ||
          newAppId == 'spotify' ||
          newAppId == 'youtube' ||
          newAppId == 'soundcloud') {
        preferredMediaId = newAppId;
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList('dock_shortcuts', dockShortcutIds);
      await prefs.setString('preferred_media', preferredMediaId);
      notifyListeners();
    }
  }

  void syncWithHeadlights(bool systemDark) {
    _applySolarDayNight();
    notifyListeners();
  }

  void toggleDayNight() {
    _isDaytime = !_isDaytime;
    if (!_manualHeadlightsOverride) { headlightsOn = _physicalHeadlightsOn; }
    notifyListeners();
  }

  Future<void> toggleLanguage() async {
    isArabic = !isArabic;
    if (activeTrackTitle == 'Ready to Play' || activeTrackTitle == 'جاهز للتشغيل') {
      activeTrackTitle = isArabic ? 'جاهز للتشغيل' : 'Ready to Play';
    }
    if (activeTrackArtist == 'Tap Play or Enable Media Sync' ||
        activeTrackArtist == 'اضغط تشغيل أو فعّل المزامنة') {
      activeTrackArtist = isArabic
          ? 'اضغط تشغيل أو فعّل المزامنة'
          : 'Tap Play or Enable Media Sync';
    }
    if (currentStreet.contains('Live GPS') || currentStreet.contains('GPS مباشر')) {
      currentStreet = isArabic
          ? 'الهرم، الجيزة • GPS مباشر'
          : 'Al Haram, Giza • Live GPS';
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_arabic', isArabic);
    notifyListeners();
  }

    void toggleObdStatus() {
    if (_obdSub != null) {
      _obdSub?.cancel();
      _obdSub = null;
      obdConnected = false;
      obdStatusText = 'Disconnected';
      notifyListeners();
      return;
    }
    obdStatusText = 'Connecting...';
    notifyListeners();
    _obdSub = _obdChannel.receiveBroadcastStream().listen(
      (event) {
        if (event is Map) {
          applyObdFrame(event);
        }
      },
      onError: (err) {
        obdConnected = false;
        obdStatusText = 'OBD Error';
        notifyListeners();
      },
    );
  }

  void applyObdFrame(Map data) {
    if (data['connected'] is bool) {
      obdConnected = data['connected'] as bool;
    }
    if (data['status'] is String) {
      obdStatusText = data['status'] as String;
    }
    if (data['rpm'] is num) {
      rpm = (data['rpm'] as num).toDouble().clamp(0.0, 8000.0);
    }
    if (data['coolant'] is num) {
      coolantTemp = (data['coolant'] as num).toDouble().clamp(-40.0, 150.0);
    }
    if (data['voltage'] is num) {
      batteryVolts = (data['voltage'] as num).toDouble().clamp(0.0, 20.0);
    }
    if (data['load'] is num) {
      engineLoad = (data['load'] as num).toDouble().clamp(0.0, 100.0);
    }
    if (data['throttle'] is num) {
      throttlePos = (data['throttle'] as num).toDouble().clamp(0.0, 100.0);
    }
    if (data['intake'] is num) {
      intakeAirTemp = (data['intake'] as num).toDouble().clamp(-40.0, 120.0);
    }
    if (data['speed'] is num) {
      recordObdSpeed((data['speed'] as num).toDouble());
      return;
    }
    notifyListeners();
  }

  void cycleAmbient() {
    ambientIndex = (ambientIndex + 1) % AppColors.presets.length;
    notifyListeners();
  }

  Future<void> togglePlayPause() async {
    await AndroidSystemBridge.sendMediaPlayPause();
    await Future.delayed(const Duration(milliseconds: 300));
    final state = await AndroidSystemBridge.getRealMediaState();
    if (state != null) {
      isPlaying = state['isPlaying'] == true;
    }
    notifyListeners();
  }

  void nextTrack() => AndroidSystemBridge.sendMediaNext();
  void previousTrack() => AndroidSystemBridge.sendMediaPrevious();

  void setGear(String newGear) {
    gear = newGear;
    notifyListeners();
  }

  Future<void> updateOdometer(int newKm) async {
    odometerKm = newKm;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('odometer_km', newKm);
    notifyListeners();
  }

  @override
  void dispose() {
    _loopTimer?.cancel();
    _mediaSyncTimer?.cancel();
    _solarCheckTimer?.cancel();
    _gpsSub?.cancel();
    _connSub?.cancel();
    _obdSub?.cancel();
    _obdSub = null;
    _illSub?.cancel();
    super.dispose();
  }

  void recordObdSpeed(double kmh) {
    final now = DateTime.now();
    obdSpeedKmh = kmh.clamp(0.0, 220.0);
    if (obdConnected && _lastObdSampleAt != null) {
      final dtSec = now.difference(_lastObdSampleAt!).inMilliseconds / 1000.0;
      if (dtSec > 0 && dtSec < 10.0) {
        final obdDeltaM = (obdSpeedKmh / 3.6) * dtSec;
        final gpsDeltaM = (gpsSpeedKmh / 3.6) * dtSec;
        double bestDeltaM = obdDeltaM;
        if (gpsSpeedKmh > 2.0 && (obdDeltaM - gpsDeltaM).abs() < 25.0) {
          bestDeltaM = (obdDeltaM * 0.6) + (gpsDeltaM * 0.4);
          activeSpeedSource = 'OBD+GPS';
        } else {
          activeSpeedSource = 'OBD';
        }
        _accumulateSmartMeters(bestDeltaM);
      }
    }
    _lastObdSampleAt = now;
    if (obdConnected && obdSpeedKmh >= 0) {
      speedKmh = (gpsSpeedKmh > 2.0 && (obdSpeedKmh - gpsSpeedKmh).abs() < 12.0)
          ? (obdSpeedKmh * 0.65) + (gpsSpeedKmh * 0.35)
          : obdSpeedKmh;
    }
    notifyListeners();
  }

  void _accumulateSmartMeters(double meters) {
    if (meters <= 0 || meters > 500) return;
    _smartMetersAccum += meters;
    if (_smartMetersAccum >= 1000.0) {
      final addKm = (_smartMetersAccum / 1000.0).floor();
      _smartMetersAccum -= addKm * 1000.0;
      odometerKm += addKm;
      SharedPreferences.getInstance().then((p) => p.setInt('odometer_km', odometerKm));
    }
  }
}










