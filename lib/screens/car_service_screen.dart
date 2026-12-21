import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/app_strings.dart';
import '../models/telemetry_state.dart';
import '../theme/app_theme.dart';
import 'obd_report_screen.dart';

class ServiceItem {
  final String id;
  final String titleEn;
  final String titleAr;
  final IconData icon;
  int intervalKm;
  int lastDoneKm;
  final int warnBeforeKm;
  String intervalUpdatedAt;
  String drivenUpdatedAt;

  ServiceItem({
    required this.id,
    required this.titleEn,
    required this.titleAr,
    required this.icon,
    required this.intervalKm,
    required this.lastDoneKm,
    required this.warnBeforeKm,
    this.intervalUpdatedAt = '',
    this.drivenUpdatedAt = '',
  });

  String title(bool isAr) => isAr ? titleAr : titleEn;
  int remainingKm(int currentOdo) => (lastDoneKm + intervalKm) - currentOdo;
  int usedKm(int currentOdo) => (currentOdo - lastDoneKm).clamp(0, 999999);
  double progress(int currentOdo) {
    final used = (currentOdo - lastDoneKm).clamp(0, intervalKm);
    return intervalKm > 0 ? (used / intervalKm).clamp(0.0, 1.0) : 0.0;
  }
}

class CarServiceScreen extends StatefulWidget {
  final TelemetryProvider telemetry;

  const CarServiceScreen({super.key, required this.telemetry});

  @override
  State<CarServiceScreen> createState() => _CarServiceScreenState();
}

class _CarServiceScreenState extends State<CarServiceScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseCtrl;
  late List<ServiceItem> _items;
  bool _loaded = false;

  String _todayString() {
    final n = DateTime.now();
    return '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
  }

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
    _items = [
      ServiceItem(
        id: 'oil',
        titleEn: 'Engine Oil & Filter',
        titleAr: 'الزيت والفلتر',
        icon: Icons.oil_barrel_rounded,
        intervalKm: 6000,
        lastDoneKm: widget.telemetry.odometerKm - 5600,
        warnBeforeKm: 500,
      ),
      ServiceItem(
        id: 'air_filter',
        titleEn: 'Air & Cabin Filters',
        titleAr: 'فلاتر الهواء والتكييف',
        icon: Icons.air_rounded,
        intervalKm: 15000,
        lastDoneKm: widget.telemetry.odometerKm - 6200,
        warnBeforeKm: 1000,
      ),
      ServiceItem(
        id: 'spark',
        titleEn: 'Spark Plugs',
        titleAr: 'البوجيهات',
        icon: Icons.electric_bolt_rounded,
        intervalKm: 30000,
        lastDoneKm: widget.telemetry.odometerKm - 12000,
        warnBeforeKm: 1500,
      ),
      ServiceItem(
        id: 'brakes',
        titleEn: 'Brake Pads',
        titleAr: 'تيل الفرامل',
        icon: Icons.album_rounded,
        intervalKm: 25000,
        lastDoneKm: widget.telemetry.odometerKm - 11000,
        warnBeforeKm: 1500,
      ),
      ServiceItem(
        id: 'belt',
        titleEn: 'Timing Belt Kit',
        titleAr: 'سير الكاتينة',
        icon: Icons.settings_suggest_rounded,
        intervalKm: 60000,
        lastDoneKm: widget.telemetry.odometerKm - 22000,
        warnBeforeKm: 3000,
      ),
    ];
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    for (final item in _items) {
      item.intervalKm = prefs.getInt('svc_int_${item.id}') ?? item.intervalKm;
      item.lastDoneKm = prefs.getInt('svc_last_${item.id}') ?? item.lastDoneKm;
      item.intervalUpdatedAt = prefs.getString('svc_int_dt_${item.id}') ?? '';
      item.drivenUpdatedAt = prefs.getString('svc_drv_dt_${item.id}') ?? '';
    }
    if (mounted) setState(() => _loaded = true);
  }

  Future<void> _saveItem(ServiceItem item) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('svc_int_${item.id}', item.intervalKm);
    await prefs.setInt('svc_last_${item.id}', item.lastDoneKm);
    await prefs.setString('svc_int_dt_${item.id}', item.intervalUpdatedAt);
    await prefs.setString('svc_drv_dt_${item.id}', item.drivenUpdatedAt);
  }

  Future<void> _resetService(ServiceItem item, bool isAr) async {
    final today = _todayString();
    setState(() {
      item.lastDoneKm = widget.telemetry.odometerKm;
      item.drivenUpdatedAt = today;
    });
    await _saveItem(item);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF065F46),
          content: Text(
            isAr
                ? 'تم تصفير ${item.titleAr} عند ${widget.telemetry.odometerKm} كم ($today)'
                : '${item.titleEn} reset at ${widget.telemetry.odometerKm} km ($today)',
          ),
        ),
      );
    }
  }

  Future<void> _editServiceDialog(ServiceItem item, AppStrings s) async {
    final odo = widget.telemetry.odometerKm;
    final oldInterval = item.intervalKm;
    final oldUsed = item.usedKm(odo);
    final intCtrl = TextEditingController(text: oldInterval.toString());
    final drivenCtrl = TextEditingController(text: oldUsed.toString());

    final res = await showDialog<List<int>>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: s.isAr ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: const Color(0xFF0F172A),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Text(item.title(s.isAr)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: intCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: s.isAr ? 'التغيير كل كام كم' : 'Change Every (km)',
                  suffixText: s.isAr ? 'كم' : 'km',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: drivenCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: s.isAr
                      ? 'ماشي عليه كام كم لحد دلوقتي؟'
                      : 'Driven Since Last Change (km)',
                  suffixText: s.isAr ? 'كم' : 'km',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(s.cancel),
            ),
            ElevatedButton(
              onPressed: () {
                final iv = int.tryParse(intCtrl.text.trim()) ?? oldInterval;
                final drv = int.tryParse(drivenCtrl.text.trim()) ?? oldUsed;
                Navigator.pop(ctx, [iv, drv]);
              },
              child: Text(s.save),
            ),
          ],
        ),
      ),
    );
    if (res != null && res[0] > 0) {
      final today = _todayString();
      setState(() {
        if (res[0] != oldInterval || item.intervalUpdatedAt.isEmpty) {
          item.intervalUpdatedAt = today;
        }
        if (res[1] != oldUsed || item.drivenUpdatedAt.isEmpty) {
          item.drivenUpdatedAt = today;
        }
        item.intervalKm = res[0];
        item.lastDoneKm = odo - res[1];
      });
      await _saveItem(item);
    }
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.telemetry;
    final s = AppStrings(t.isArabic);
    final odo = t.odometerKm;
    final accent = t.ambient.primary;

    final dueItems =
        _items.where((i) => i.remainingKm(odo) <= i.warnBeforeKm).toList();
    final highTemp = t.coolantTemp >= 100;
    final lowVolt = t.batteryVolts < 12.1 || t.batteryVolts > 14.8;
    final hasAnyAlert = dueItems.isNotEmpty || highTemp || lowVolt;

    return Directionality(
      textDirection: s.isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: AppColors.bgObsidian,
        appBar: AppBar(
          backgroundColor: const Color(0xFF0B1220),
          elevation: 0,
          title: Text(
            s.serviceTitle,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: ElevatedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ObdReportScreen(telemetry: t),
                  ),
                ),
                icon: const Icon(Icons.analytics_rounded, size: 17),
                label: Text(s.obdReport),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF10B981),
                  foregroundColor: Colors.black,
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ],
        ),
        body: !_loaded
            ? Center(child: CircularProgressIndicator(color: accent))
            : ListView(
                padding: const EdgeInsets.all(14),
                children: [
                  if (hasAnyAlert)
                    AnimatedBuilder(
                      animation: _pulseCtrl,
                      builder: (_, _) {
                        final glow = 0.25 + (_pulseCtrl.value * 0.45);
                        final alertColor = (highTemp ||
                                dueItems.any((i) => i.remainingKm(odo) <= 0))
                            ? const Color(0xFFEF4444)
                            : const Color(0xFFF59E0B);
                        return Container(
                          margin: const EdgeInsets.only(bottom: 14),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                alertColor.withValues(alpha: 0.26),
                                const Color(0xFF0F172A),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: alertColor.withValues(alpha: glow + 0.25),
                              width: 1.8,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: alertColor.withValues(alpha: glow * 0.45),
                                blurRadius: 18,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.warning_amber_rounded,
                                color: alertColor,
                                size: 34,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.isAr
                                          ? 'خد بالك • تنبيه صيانة'
                                          : 'TAKE CARE • SERVICE ALERT',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w900,
                                        color: alertColor,
                                      ),
                                    ),
                                    if (dueItems.isNotEmpty)
                                      Text(
                                        '${dueItems.first.title(s.isAr)}: ${dueItems.first.remainingKm(odo) <= 0 ? s.overdue : (s.isAr ? "فاضل ${dueItems.first.remainingKm(odo)} كم" : "${dueItems.first.remainingKm(odo)} km left")}',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ..._items.map((item) {
                    final rem = item.remainingKm(odo);
                    final prog = item.progress(odo);
                    final c = rem <= 0
                        ? const Color(0xFFEF4444)
                        : (rem <= item.warnBeforeKm
                            ? const Color(0xFFF59E0B)
                            : const Color(0xFF10B981));
                    final intDateTxt = item.intervalUpdatedAt.isNotEmpty
                        ? ' (${item.intervalUpdatedAt})'
                        : '';
                    final drvDateTxt = item.drivenUpdatedAt.isNotEmpty
                        ? ' (${item.drivenUpdatedAt})'
                        : '';
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0E1626),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: rem <= item.warnBeforeKm
                              ? c.withValues(alpha: 0.65)
                              : Colors.white.withValues(alpha: 0.08),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: c.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(item.icon, size: 20, color: c),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.title(s.isAr),
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      s.isAr
                                          ? 'كل ${item.intervalKm} كم$intDateTxt • ماشي ${item.usedKm(odo)} كم$drvDateTxt'
                                          : 'Every ${item.intervalKm} km$intDateTxt • Used: ${item.usedKm(odo)} km$drvDateTxt',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                rem <= 0
                                    ? s.overdue
                                    : (s.isAr ? 'باقي $rem كم' : '$rem km left'),
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w900,
                                  color: c,
                                ),
                              ),
                              const SizedBox(width: 6),
                              IconButton(
                                onPressed: () => _editServiceDialog(item, s),
                                icon: const Icon(Icons.edit_rounded, size: 18),
                                color: AppColors.textSecondary,
                              ),
                              TextButton(
                                onPressed: () => _resetService(item, s.isAr),
                                style: TextButton.styleFrom(
                                  backgroundColor: c.withValues(alpha: 0.15),
                                  foregroundColor: c,
                                ),
                                child: Text(
                                  s.reset,
                                  style: const TextStyle(fontWeight: FontWeight.w900),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: prog,
                              minHeight: 7,
                              backgroundColor: Colors.white10,
                              valueColor: AlwaysStoppedAnimation<Color>(c),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
      ),
    );
  }
}
