import '../widgets/about_dialog.dart';
import '../widgets/service_alert_banner.dart';
import 'car_service_screen.dart';
import 'obd_report_screen.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/telemetry_state.dart';
import '../services/android_system_bridge.dart';
import '../theme/app_theme.dart';
import '../widgets/bottom_telemetry_bar.dart';
import '../widgets/car_stage_view.dart';
import '../widgets/media_player_card.dart';
import '../widgets/mini_map_card.dart';
import '../widgets/official_app_icon.dart';
import '../widgets/speedometer_gauge.dart';
import '../widgets/top_status_bar.dart';

class LauncherHomeScreen extends StatefulWidget {
  const LauncherHomeScreen({super.key});

  @override
  State<LauncherHomeScreen> createState() => _LauncherHomeScreenState();
}

class _LauncherHomeScreenState extends State<LauncherHomeScreen> with WidgetsBindingObserver {
  final TelemetryProvider _telemetry = TelemetryProvider();
  bool _isRightPanelExpanded = true;
  late Timer _clockTimer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _applySystemIllumination();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkFirstRunPermissions());
  }

  Future<void> _checkFirstRunPermissions() async {
    await _telemetry.requestAllPermissions();
    final prefs = await SharedPreferences.getInstance();
    final setupDone = prefs.getBool('initial_setup_done') ?? false;
    if (!setupDone && mounted) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.panelSurface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text(
            'Aveo Cockpit Quick Setup',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          content: const Text(
            'Grant permissions once to sync Anghami/Radio tracks and lock Aveo Cockpit as your main launcher.',
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await prefs.setBool('initial_setup_done', true);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Done'),
            ),
            ElevatedButton(
              onPressed: () => AndroidSystemBridge.openNotificationAccessSettings(),
              child: const Text('1. Enable Media Sync'),
            ),
            ElevatedButton(
              onPressed: () => AndroidSystemBridge.openDefaultLauncherSettings(),
              child: const Text('2. Set Default Home'),
            ),
          ],
        ),
      );
    }
  }

  @override
  void didChangePlatformBrightness() {
    _applySystemIllumination();
  }

  void _applySystemIllumination() {
    final brightness =
        WidgetsBinding.instance.platformDispatcher.platformBrightness;
    _telemetry.syncWithHeadlights(brightness == Brightness.dark);
  }

  @override
  void dispose() {
    _clockTimer.cancel();
    _telemetry.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _showShortcutPicker(int slotIndex) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.panelSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Choose Shortcut App (Long Press to Replace)',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: AndroidSystemBridge.availableApps.map((app) {
                  return ActionChip(
                    avatar: OfficialAppIcon(app: app, size: 22),
                    label: Text(app.name),
                    onPressed: () {
                      _telemetry.replaceDockShortcut(slotIndex, app.id);
                      Navigator.pop(ctx);
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showFullDeviceAppDrawer() {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Apps',
      barrierColor: Colors.black87,
      pageBuilder: (ctx, a1, a2) {
        String searchQuery = '';
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final accent = _telemetry.ambient.primary;
            return Scaffold(
              backgroundColor: AppColors.bgObsidian,
              body: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(Icons.grid_view_rounded, color: accent, size: 28),
                          const SizedBox(width: 12),
                          const Text(
                            'All Installed Apps',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 24),
                          Expanded(
                            child: TextField(
                              style: const TextStyle(color: AppColors.textPrimary),
                              decoration: InputDecoration(
                                hintText: 'Search apps...',
                                hintStyle: const TextStyle(color: AppColors.textSecondary),
                                prefixIcon: Icon(Icons.search, color: accent),
                                filled: true,
                                fillColor: Colors.white10,
                                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                              onChanged: (val) => setModalState(() => searchQuery = val),
                            ),
                          ),
                          const SizedBox(width: 16),
                          IconButton(
                            onPressed: () => Navigator.pop(ctx),
                            icon: const Icon(Icons.close_rounded, color: Colors.white, size: 32),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Expanded(
                        child: FutureBuilder<List<AppInfo>>(
                          future: AndroidSystemBridge.getAllInstalledApps(),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return Center(
                                child: CircularProgressIndicator(color: accent),
                              );
                            }
                            final allApps = snapshot.data ?? [];
                            final apps = searchQuery.isEmpty
                                ? allApps
                                : allApps
                                    .where((a) => a.name
                                        .toLowerCase()
                                        .contains(searchQuery.toLowerCase()))
                                    .toList();
                            if (apps.isEmpty) {
                              return const Center(
                                child: Text(
                                  'No apps found',
                                  style: TextStyle(color: AppColors.textSecondary, fontSize: 16),
                                ),
                              );
                            }
                            return GridView.builder(
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 6,
                                childAspectRatio: 0.92,
                                crossAxisSpacing: 16,
                                mainAxisSpacing: 16,
                              ),
                              itemCount: apps.length,
                              itemBuilder: (context, idx) {
                                final app = apps[idx];
                                return InkWell(
                                  onTap: () {
                                    Navigator.pop(ctx);
                                    AndroidSystemBridge.launchAnyPackage(app.packageName);
                                  },
                                  borderRadius: BorderRadius.circular(18),
                                  child: Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.06),
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(
                                        color: Colors.white.withValues(alpha: 0.12),
                                      ),
                                    ),
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        if (app.icon != null)
                                          Image.memory(app.icon!, width: 52, height: 52)
                                        else
                                          Icon(Icons.android_rounded, size: 52, color: accent),
                                        const SizedBox(height: 8),
                                        Text(
                                          app.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showSetupSheet() {
    final odoController =
        TextEditingController(text: _telemetry.odometerKm.toString());
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.panelSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final accent = _telemetry.ambient.primary;
        return Padding(
          padding: EdgeInsets.fromLTRB(
              24, 20, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                        _telemetry.isArabic ? 'التحكم • أفيو درايف' : 'Control • Aveo Drive',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: odoController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                      labelText: _telemetry.isArabic ? 'عداد الكيلومتر الفعلي (كم)' : 'Actual Car Odometer (KM)',
                        filled: true,
                        fillColor: Colors.white10,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    height: 54,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.check_rounded),
                      label: Text((_telemetry.isArabic ? 'حفظ العداد' : 'Save KM')),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () {
                        final val = int.tryParse(odoController.text);
                        if (val != null) _telemetry.updateOdometer(val);
                        Navigator.pop(ctx);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  _CockpitActionTile(
                    icon: Icons.music_note_rounded,
                    label: _telemetry.isArabic ? 'مزامنة الميديا' : 'Media Sync',
                    color: const Color(0xFF38BDF8),
                    onTap: () =>
                        AndroidSystemBridge.openNotificationAccessSettings(),
                  ),
                  _CockpitActionTile(
                    icon: Icons.restart_alt_rounded,
                    label: _telemetry.isArabic ? 'ضبط التطبيقات' : 'Reset Apps',
                    color: const Color(0xFFF59E0B),
                    onTap: () => AndroidSystemBridge.openAppDetailsSettings(),
                  ),
                  _CockpitActionTile(
                    icon: Icons.info_outline_rounded,
                    label: _telemetry.isArabic ? 'حول' : 'About',
                    color: const Color(0xFF06B6D4),
                    onTap: () {
                      Navigator.pop(ctx);
                      AveoAboutDialog.show(context, isArabic: _telemetry.isArabic, accent: accent);
                    },
                  ),
                  _CockpitActionTile(
                    icon: Icons.home_rounded,
                    label: _telemetry.isArabic ? 'اللانشر' : 'Launcher',
                    color: const Color(0xFF818CF8),
                    onTap: () =>
                        AndroidSystemBridge.openDefaultLauncherSettings(),
                  ),
                  _CockpitActionTile(
                    icon: Icons.analytics_rounded,
                    label: _telemetry.isArabic ? 'تقرير الفحص' : 'OBD Report',
                    color: const Color(0xFF10B981),
                    onTap: () {
                      Navigator.pop(ctx);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              ObdReportScreen(telemetry: _telemetry),
                        ),
                      );
                    },
                  ),
                                    _CockpitActionTile(
                    icon: Icons.translate_rounded,
                    label: _telemetry.isArabic ? 'English' : 'العربية',
                    color: const Color(0xFF06B6D4),
                    onTap: () {
                      _telemetry.toggleLanguage();
                      Navigator.pop(ctx);
                    },
                  ),
                  _CockpitActionTile(
                    icon: Icons.settings_rounded,
                    label: _telemetry.isArabic ? 'الإعدادات' : 'Settings',
                    color: const Color(0xFF94A3B8),
                    onTap: () {
                      Navigator.pop(ctx);
                      AndroidSystemBridge.openSystemSettings();
                    },
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRightSidebarDock(Color accent, bool isDay) {
    final hour12 = _now.hour % 12 == 0 ? 12 : _now.hour % 12;
    final hh = hour12.toString().padLeft(2, '0');
    final mm = _now.minute.toString().padLeft(2, '0');
    final amPm = _now.hour >= 12 ? 'PM' : 'AM';

    return Container(
      width: 86,
      margin: const EdgeInsets.fromLTRB(0, 10, 10, 10),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: AppTheme.luxuryCard(accent: accent, isDaytime: isDay),
      child: Column(
        children: [
          GestureDetector(
            onTap: () => AndroidSystemBridge.openDateTimeSettings(),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 5),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: accent.withValues(alpha: 0.45)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '$hh:$mm',
                      maxLines: 1,
                      softWrap: false,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    amPm,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: accent,
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          _SidebarActionIcon(
            icon: Icons.bluetooth_connected_rounded,
            label: _telemetry.isArabic ? 'اتصال' : 'Connect',
            accent: accent,
            onTap: () => AndroidSystemBridge.openBluetoothApp(),
          ),
          const SizedBox(height: 6),
          _SidebarActionIcon(
            icon: Icons.call_rounded,
            label: _telemetry.isArabic ? 'الهاتف' : 'Phone',
            accent: accent,
            onTap: () => AndroidSystemBridge.openPhoneDialer(),
          ),
          const SizedBox(height: 6),
          _SidebarActionIcon(
            icon: Icons.apps_rounded,
            label: _telemetry.isArabic ? 'التطبيقات' : 'Apps',
            accent: accent,
            isHighlighted: true,
            onTap: _showFullDeviceAppDrawer,
          ),
          const SizedBox(height: 6),
          _SidebarActionIcon(
            icon: Icons.build_circle_rounded,
            label: _telemetry.isArabic ? 'الصيانة' : 'Service',
            accent: const Color(0xFF10B981),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => CarServiceScreen(telemetry: _telemetry),
              ),
            ),
          ),
          const SizedBox(height: 6),
          _SidebarActionIcon(
            icon: Icons.settings_rounded,
            label: _telemetry.isArabic ? 'الإعدادات' : 'Settings',
            accent: accent,
            onTap: () => AndroidSystemBridge.openSystemSettings(),
          ),
          const Spacer(),
          _SidebarActionIcon(
            icon: Icons.tune_rounded,
            label: _telemetry.isArabic ? 'التحكم' : 'Control',
            accent: accent,
            onTap: _showSetupSheet,
          ),
        ],
      ),
    );
  }

  Widget _buildFullScreenShortcutBar(Color accent, bool isDay) {
    return Container(
      margin: const EdgeInsets.fromLTRB(24, 6, 24, 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: AppTheme.luxuryCard(accent: accent, isDaytime: isDay),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: List.generate(_telemetry.dockShortcutIds.length, (idx) {
          final appId = _telemetry.dockShortcutIds[idx];
          final app = AndroidSystemBridge.getAppById(appId);
          return InkWell(
            onTap: () => AndroidSystemBridge.launchShortcut(app),
            onLongPress: () => _showShortcutPicker(idx),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: accent.withValues(alpha: 0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  OfficialAppIcon(app: app, size: 26),
                  const SizedBox(width: 8),
                  Text(
                    app.name,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.bgObsidian,
        body: AnimatedBuilder(
          animation: _telemetry,
          builder: (context, _) {
            final isDay = _telemetry.isDaytime;
            final ambient = _telemetry.ambient;
            final accent = ambient.primary;

            return Row(
              children: [
                // 1. القسم الأيسر: خلفية السيارة المتحركة + العدادات + شريط الحالة العلوي والسفلي
                Expanded(
                  flex: _isRightPanelExpanded ? 60 : 100,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Stack(children: [CarStageView(
                        speed: _telemetry.speedKmh,
                        roadOffset: _telemetry.roadOffset,
                        cloudOffset: _telemetry.cloudOffset,
                        isDaytime: isDay,
                        headlightsOn: _telemetry.headlightsOn,
                        isFullScreen: !_isRightPanelExpanded,
                        ambient: ambient,
                      ), Positioned.fill(child: Align(alignment: const Alignment(0, -0.68), child: ServiceAlertBanner(telemetry: _telemetry)))]),
                      SafeArea(
                        right: false,
                        child: Column(
                          children: [
                            TopStatusBar(
                              isDaytime: isDay,
                              isArabic: _telemetry.isArabic,
                              headlightsOn: _telemetry.headlightsOn,
                              obdConnected: _telemetry.obdConnected,
                              gpsActive: _telemetry.gpsActive,
                              wifiConnected: _telemetry.wifiConnected,
                              networkType: _telemetry.networkType,
                              weatherTempText: _telemetry.weatherTempText,
                              isRightPanelExpanded: _isRightPanelExpanded,
                              ambient: ambient,
                              onToggleDayNight: _telemetry.toggleDayNight,
                              onToggleHeadlights: _telemetry.toggleHeadlights,
                              onToggleObd: _telemetry.toggleObdStatus,
                              onCycleAmbient: _telemetry.cycleAmbient,
                              onToggleRightPanel: () => setState(() =>
                                  _isRightPanelExpanded = !_isRightPanelExpanded),
                            ),
                            const Spacer(),
                            DualCockpitCluster(
                              speed: _telemetry.speedKmh,
                              rpm: _telemetry.rpm,
                              gear: _telemetry.gear,
                              primaryAccent: accent,
                              secondaryAccent: ambient.secondary,
                              onGearTap: (nextGear) => _telemetry.setGear(nextGear),
                            ),
                            const SizedBox(height: 6),
                            BottomTelemetryBar(
                              odometerKm: _telemetry.odometerKm,
                              coolantTemp: _telemetry.coolantTemp,
                              batteryVolts: _telemetry.batteryVolts,
                              engineLoad: _telemetry.engineLoad,
                              obdConnected: _telemetry.obdConnected,
                              isArabic: _telemetry.isArabic,
                              accent: accent,
                            ),
                            if (!_isRightPanelExpanded)
                              _buildFullScreenShortcutBar(accent, isDay),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // 2. القسم الأوسط (عند التوسيع): الخريطة الحية + مشغل الميديا بالكامل
                if (_isRightPanelExpanded)
                  Expanded(
                    flex: 40,
                    child: SafeArea(
                      left: false,
                      right: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(0, 10, 10, 10),
                        child: Column(
                          children: [
                            Expanded(
                              flex: 48,
                              child: MiniMapCard(
                                isArabic: _telemetry.isArabic,
                              location: _telemetry.currentLatLng,
                                heading: _telemetry.heading,
                                streetName: _telemetry.currentStreet,
                                accent: accent,
                                isDaytime: isDay,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Expanded(
                              flex: 52,
                              child: MediaPlayerCard(
                            isArabic: _telemetry.isArabic,
                                isPlaying: _telemetry.isPlaying,
                                progress: _telemetry.trackProgress,
                                activeApp: _telemetry.activeMediaApp,
                                trackTitle: _telemetry.activeTrackTitle,
                                trackArtist: _telemetry.activeTrackArtist,
                                elapsedText: _telemetry.elapsedText,
                                durationText: _telemetry.durationText,
                                accent: accent,
                                isDaytime: isDay,
                                dockShortcutIds: _telemetry.dockShortcutIds,
                                preferredMedia: _telemetry.preferredMediaApp,
                                onPlayPause: _telemetry.togglePlayPause,
                                onNextTrack: _telemetry.nextTrack,
                                onPreviousTrack: _telemetry.previousTrack,
                                onRequestReplaceShortcut: _showShortcutPicker,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                // 3. البار الجانبي الرأسي الثابت على أقصى اليمين (الساعة + الاختصارات + التطبيقات + الإعدادات)
                SafeArea(
                  left: false,
                  child: _buildRightSidebarDock(accent, isDay),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SidebarActionIcon extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color accent;
  final bool isHighlighted;
  final VoidCallback onTap;

  const _SidebarActionIcon({
    required this.icon,
    required this.label,
    required this.accent,
    this.isHighlighted = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 7),
        decoration: BoxDecoration(
          color: isHighlighted
              ? accent.withValues(alpha: 0.22)
              : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isHighlighted
                ? accent.withValues(alpha: 0.65)
                : Colors.white.withValues(alpha: 0.10),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 20,
              color: isHighlighted ? accent : AppColors.textPrimary,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: isHighlighted ? accent : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}










class _CockpitActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _CockpitActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 128,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withValues(alpha: 0.45), width: 1.2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.20),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 20, color: color),
              ),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    letterSpacing: 0.2,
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
















