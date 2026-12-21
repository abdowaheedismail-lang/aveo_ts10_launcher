import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class BottomTelemetryBar extends StatelessWidget {
  final int odometerKm;
  final double coolantTemp;
  final double batteryVolts;
  final double engineLoad;
  final bool obdConnected;
  final bool isArabic;
  final Color accent;

  const BottomTelemetryBar({
    super.key,
    required this.odometerKm,
    required this.coolantTemp,
    required this.batteryVolts,
    this.engineLoad = 0.0,
    this.obdConnected = false,
    this.isArabic = false,
    required this.accent,
  });

  String _formatOdo(int km) {
    return km.toString().replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]},',
        );
  }

  @override
  Widget build(BuildContext context) {
    final loadColor = engineLoad >= 85
        ? const Color(0xFFEF4444)
        : (engineLoad >= 65 ? const Color(0xFFF59E0B) : accent);

    return Container(
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF070C16).withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: obdConnected
              ? const Color(0xFF10B981).withValues(alpha: 0.35)
              : Colors.white.withValues(alpha: 0.08),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _MetricItem(
            icon: Icons.thermostat_rounded,
            label: isArabic ? 'الحرارة' : 'COOLANT',
            value: '${coolantTemp.round()}°C',
            accent: coolantTemp >= 102 ? const Color(0xFFEF4444) : accent,
          ),
          Container(width: 1, height: 22, color: Colors.white12),
          _MetricItem(
            icon: Icons.add_road_rounded,
            label: isArabic ? 'العداد' : 'ODOMETER',
            value: '${_formatOdo(odometerKm)} km',
            accent: accent,
          ),
          Container(width: 1, height: 22, color: Colors.white12),
          _MetricItem(
            icon: Icons.battery_charging_full_rounded,
            label: isArabic ? 'البطارية' : 'BATTERY',
            value: '${batteryVolts.toStringAsFixed(1)} V',
            accent: batteryVolts < 12.1 ? const Color(0xFFF59E0B) : accent,
          ),
          Container(width: 1, height: 22, color: Colors.white12),
          _MetricItem(
            icon: Icons.speed_rounded,
            label: isArabic ? 'الحمل' : 'LOAD',
            value: '${engineLoad.round()}%',
            accent: loadColor,
          ),
        ],
      ),
    );
  }
}

class _MetricItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color accent;

  const _MetricItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: accent),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 8.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: AppColors.textSecondary,
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

