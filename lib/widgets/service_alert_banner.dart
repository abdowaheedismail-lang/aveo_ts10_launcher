import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/telemetry_state.dart';
import '../screens/car_service_screen.dart';

class _AlertEntry {
  final String id;
  final String nameAr;
  final String nameEn;
  final int remKm;
  final Color baseColor;

  _AlertEntry({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.remKm,
    required this.baseColor,
  });

  bool get isDanger => remKm <= 0;
  Color get displayColor => isDanger ? const Color(0xFFEF4444) : baseColor;
}

class ServiceAlertBanner extends StatefulWidget {
  final TelemetryProvider telemetry;
  const ServiceAlertBanner({super.key, required this.telemetry});

  @override
  State<ServiceAlertBanner> createState() => _ServiceAlertBannerState();
}

class _ServiceAlertBannerState extends State<ServiceAlertBanner>
    with SingleTickerProviderStateMixin {
  late AnimationController _blinkCtrl;
  bool _dismissed = false;
  List<_AlertEntry> _alerts = [];

  @override
  void initState() {
    super.initState();
    _blinkCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..repeat(reverse: true);
    widget.telemetry.addListener(_onTelemetryChange);
    _check();
  }

  @override
  void dispose() {
    _blinkCtrl.dispose();
    widget.telemetry.removeListener(_onTelemetryChange);
    super.dispose();
  }

  void _onTelemetryChange() {
    _check();
  }

  Future<void> _check() async {
    final prefs = await SharedPreferences.getInstance();
    final odo = widget.telemetry.odometerKm;
    final defs = [
      {'id': 'oil', 'ar': 'الزيت والفلتر', 'en': 'Engine Oil & Filter', 'int': 6000, 'defaultUsed': 5600, 'warn': 500, 'color': const Color(0xFFF59E0B)},
      {'id': 'air_filter', 'ar': 'فلاتر الهواء والتكييف', 'en': 'Air & Cabin Filters', 'int': 15000, 'defaultUsed': 6200, 'warn': 1000, 'color': const Color(0xFF38BDF8)},
      {'id': 'spark', 'ar': 'البوجيهات', 'en': 'Spark Plugs', 'int': 30000, 'defaultUsed': 12000, 'warn': 1500, 'color': const Color(0xFFA855F7)},
      {'id': 'brakes', 'ar': 'تيل الفرامل', 'en': 'Brake Pads', 'int': 25000, 'defaultUsed': 11000, 'warn': 1500, 'color': const Color(0xFFF43F5E)},
      {'id': 'belt', 'ar': 'سير الكاتينة', 'en': 'Timing Belt Kit', 'int': 60000, 'defaultUsed': 22000, 'warn': 3000, 'color': const Color(0xFF14B8A6)},
    ];

    final found = <_AlertEntry>[];
    for (final d in defs) {
      final id = d['id'] as String;
      final interval = prefs.getInt('svc_int_$id') ?? (d['int'] as int);
      final defaultLastDone = odo - (d['defaultUsed'] as int);
      final lastDone = prefs.getInt('svc_last_$id') ?? defaultLastDone;
      final rem = (lastDone + interval) - odo;

      final snoozedAt = prefs.getInt('svc_snooze_$id');
      final isSnoozed = snoozedAt != null && (odo - snoozedAt) < 100;

      if (rem <= (d['warn'] as int) && !isSnoozed) {
        found.add(_AlertEntry(
          id: id,
          nameAr: d['ar'] as String,
          nameEn: d['en'] as String,
          remKm: rem,
          baseColor: d['color'] as Color,
        ));
      }
    }

    // الترتيب من الأخطر (أقل كم متبقي) للأقل خطورة
    found.sort((a, b) => a.remKm.compareTo(b.remKm));

    if (mounted) {
      setState(() {
        _alerts = found;
        if (found.isNotEmpty) _dismissed = false;
      });
    }
  }

  Future<void> _snoozeAllVisible() async {
    final prefs = await SharedPreferences.getInstance();
    final odo = widget.telemetry.odometerKm;
    for (final a in _alerts) {
      await prefs.setInt('svc_snooze_${a.id}', odo);
    }
    if (mounted) {
      setState(() => _dismissed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_dismissed || _alerts.isEmpty) return const SizedBox.shrink();
    final isAr = widget.telemetry.isArabic;
    final hasDanger = _alerts.any((a) => a.isDanger);
    final frameColor = hasDanger ? const Color(0xFFEF4444) : _alerts.first.displayColor;
    final shown = _alerts.take(3).toList();

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: AnimatedBuilder(
            animation: _blinkCtrl,
            builder: (_, _) {
              final pulseAlpha = 0.25 + (_blinkCtrl.value * 0.45);
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 12),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xF00F172A),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: frameColor.withValues(alpha: hasDanger ? (0.55 + _blinkCtrl.value * 0.45) : 0.9),
                    width: 1.8,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: frameColor.withValues(alpha: hasDanger ? pulseAlpha : 0.30),
                      blurRadius: 18,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // العنوان الرئيسي + عدد التنبيهات
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Opacity(
                          opacity: hasDanger ? (0.35 + _blinkCtrl.value * 0.65) : 1.0,
                          child: Icon(Icons.warning_amber_rounded, color: frameColor, size: 22),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            isAr
                                ? 'خد بالك • تنبيه صيانة (${_alerts.length})'
                                : 'TAKE CARE • SERVICE ALERT (${_alerts.length})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w900,
                              color: frameColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // صفوف البنود (كل واحد بلون مختلف، والأخطر جنبه مثلث بينوّر ويطفي)
                    ...List.generate(shown.length, (idx) {
                      final entry = shown[idx];
                      final isMostCritical = idx == 0;
                      final c = entry.displayColor;
                      final name = isAr ? entry.nameAr : entry.nameEn;
                      final text = entry.isDanger
                          ? (isAr ? '$name: عدّى موعد التغيير!' : '$name: Service overdue!')
                          : (isAr ? '$name: باقي ${entry.remKm} كم' : '$name: ${entry.remKm} km left');

                      return Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: c.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: c.withValues(alpha: isMostCritical ? (0.55 + _blinkCtrl.value * 0.45) : 0.6),
                            width: isMostCritical ? 1.4 : 1.0,
                          ),
                        ),
                        child: Row(
                          children: [
                            if (isMostCritical)
                              Opacity(
                                opacity: 0.25 + (_blinkCtrl.value * 0.75),
                                child: Icon(Icons.warning_amber_rounded, color: c, size: 17),
                              )
                            else
                              Icon(Icons.circle, color: c, size: 9),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                text,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 6),
                    // الزراير
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          height: 32,
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => CarServiceScreen(telemetry: widget.telemetry),
                                ),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: frameColor,
                              foregroundColor: Colors.black,
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              shape: const StadiumBorder(),
                            ),
                            child: Text(
                              isAr ? 'فتح الصيانة' : 'Open Service',
                              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          height: 32,
                          child: OutlinedButton(
                            onPressed: _snoozeAllVisible,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: Colors.white24),
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                              shape: const StadiumBorder(),
                            ),
                            child: Text(
                              isAr ? 'إغلاق (تأجيل 100 كم)' : 'Close (Snooze 100 km)',
                              style: const TextStyle(fontSize: 11.5),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
