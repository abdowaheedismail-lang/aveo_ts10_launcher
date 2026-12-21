import 'package:flutter/material.dart';
import '../services/android_system_bridge.dart';
import '../theme/app_theme.dart';
import 'about_dialog.dart';

class TopStatusBar extends StatelessWidget {
  final bool isDaytime;
  final bool isArabic;
  final bool headlightsOn;
  final bool obdConnected;
  final bool gpsActive;
  final bool wifiConnected;
  final String networkType;
  final String weatherTempText;
  final bool isRightPanelExpanded;
  final AmbientPreset ambient;
  final VoidCallback onToggleDayNight;
  final VoidCallback onToggleHeadlights;
  final VoidCallback onToggleObd;
  final VoidCallback onCycleAmbient;
  final VoidCallback onToggleRightPanel;

  const TopStatusBar({
    super.key,
    required this.isDaytime,
    this.isArabic = false,
    required this.headlightsOn,
    required this.obdConnected,
    required this.gpsActive,
    required this.wifiConnected,
    this.networkType = 'Wi-Fi',
    this.weatherTempText = '--°',
    required this.isRightPanelExpanded,
    required this.ambient,
    required this.onToggleDayNight,
    required this.onToggleHeadlights,
    required this.onToggleObd,
    required this.onCycleAmbient,
    required this.onToggleRightPanel,
  });

  String _formattedDate() {
    final now = DateTime.now();
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${days[now.weekday - 1]}, ${now.day} ${months[now.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    final accent = ambient.primary;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 6, 4),
      child: Row(
        children: [
          _StatusPill(
            icon: Icons.directions_car_filled_rounded,
            label: (isArabic ? 'كاربلاي' : 'CarPlay'),
            color: accent,
            onTap: () => AndroidSystemBridge.openBluetoothAndCarPlay(),
          ),
          const SizedBox(width: 4),
          _StatusPill(
            icon: Icons.developer_board_rounded,
            label: obdConnected ? (isArabic ? 'متصل' : 'OBD ON') : (isArabic ? 'أو بي دي' : 'OBD'),
            color: obdConnected ? const Color(0xFF10B981) : AppColors.textSecondary,
            onTap: onToggleObd,
          ),
          const SizedBox(width: 4),
          _StatusPill(
            icon: isDaytime ? Icons.wb_sunny_rounded : Icons.nightlight_round,
            label: isDaytime ? (isArabic ? 'نهاري' : 'Day') : (isArabic ? 'ليلي' : 'Night'),
            color: isDaytime ? const Color(0xFFFFB300) : const Color(0xFF82B1FF),
            onTap: onToggleDayNight,
          ),
          const SizedBox(width: 4),
          _StatusPill(
            icon: headlightsOn ? Icons.highlight_rounded : Icons.lightbulb_outline_rounded,
            label: headlightsOn
                ? (isArabic ? 'النور ON' : 'Lights ON')
                : (isArabic ? 'النور' : 'Lights'),
            color: headlightsOn ? const Color(0xFF38BDF8) : AppColors.textSecondary,
            onTap: onToggleHeadlights,
          ),
          const SizedBox(width: 4),
          _StatusPill(
            icon: Icons.palette_outlined,
            label: (isArabic ? 'الثيم' : 'Theme'),
            color: accent,
            onTap: onCycleAmbient,
          ),
          const SizedBox(width: 4),
          _StatusPill(
            icon: Icons.info_outline_rounded,
            label: isArabic ? 'حول' : 'About',
            color: const Color(0xFF06B6D4),
            onTap: () => AveoAboutDialog.show(
              context,
              isArabic: isArabic,
              accent: accent,
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF0A101D).withValues(alpha: 0.90),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isDaytime ? Icons.wb_sunny_rounded : Icons.nights_stay_rounded,
                  size: 15,
                  color: isDaytime ? const Color(0xFFFFCA28) : const Color(0xFF90CAF9),
                ),
                const SizedBox(width: 4),
                Text(
                  weatherTempText,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textPrimary,
                  ),
                ),
                Container(
                  height: 12,
                  width: 1,
                  margin: const EdgeInsets.symmetric(horizontal: 7),
                  color: Colors.white24,
                ),
                Text(
                  _formattedDate(),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(width: 7),
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: gpsActive ? const Color(0xFF10B981) : Colors.white24,
                    boxShadow: gpsActive
                        ? [
                            BoxShadow(
                              color: const Color(0xFF10B981).withValues(alpha: 0.85),
                              blurRadius: 6,
                              spreadRadius: 1,
                            )
                          ]
                        : [],
                  ),
                ),
                const SizedBox(width: 7),
                GestureDetector(
                  onTap: () => AndroidSystemBridge.openWifiSettings(),
                  child: _buildDynamicNetworkBadge(accent),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onToggleRightPanel,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: accent.withValues(alpha: 0.7)),
                ),
                child: Icon(
                  isRightPanelExpanded
                      ? Icons.keyboard_double_arrow_right_rounded
                      : Icons.keyboard_double_arrow_left_rounded,
                  size: 18,
                  color: accent,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDynamicNetworkBadge(Color accent) {
    if (!wifiConnected || networkType == 'Offline') {
      return const Icon(
        Icons.signal_cellular_off_rounded,
        size: 16,
        color: Colors.white38,
      );
    }
    if (networkType == '4G') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
        decoration: BoxDecoration(
          color: const Color(0xFF10B981).withValues(alpha: 0.22),
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.7)),
        ),
        child: const Text(
          '4G',
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w900,
            color: Color(0xFF10B981),
          ),
        ),
      );
    }
    return Icon(
      Icons.wifi_rounded,
      size: 16,
      color: accent,
    );
  }
}

class _StatusPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _StatusPill({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFF0A101D).withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withValues(alpha: 0.45)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 3),
            Text(
              label,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}





