import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class DualCockpitCluster extends StatelessWidget {
  final double speed;
  final double rpm;
  final String gear;
  final Color primaryAccent;
  final Color secondaryAccent;
  final ValueChanged<String> onGearTap;

  const DualCockpitCluster({
    super.key,
    required this.speed,
    required this.rpm,
    required this.gear,
    required this.primaryAccent,
    required this.secondaryAccent,
    required this.onGearTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // العدّاد الأيسر: السرعة KM/H
          _LuxuryPodGauge(
            value: speed,
            maxValue: 180,
            unit: 'KM/H',
            displayText: speed.round().toString(),
            stepInterval: 30,
            primaryAccent: primaryAccent,
            secondaryAccent: secondaryAccent,
          ),

          // العدّاد الأيمن: عدد اللفات RPM + مؤشر الفتيس
          _LuxuryPodGauge(
            value: rpm / 1000,
            maxValue: 7.0,
            unit: 'RPM x1000',
            displayText: (rpm / 1000).toStringAsFixed(1),
            stepInterval: 1,
            primaryAccent: secondaryAccent,
            secondaryAccent: const Color(0xFFFF3D00),
            badgeText: gear,
            onBadgeTap: () {
              const gears = ['P', 'R', 'N', 'D'];
              onGearTap(gears[(gears.indexOf(gear) + 1) % gears.length]);
            },
          ),
        ],
      ),
    );
  }
}

class _LuxuryPodGauge extends StatelessWidget {
  final double value;
  final double maxValue;
  final String unit;
  final String displayText;
  final int stepInterval;
  final Color primaryAccent;
  final Color secondaryAccent;
  final String? badgeText;
  final VoidCallback? onBadgeTap;

  const _LuxuryPodGauge({
    required this.value,
    required this.maxValue,
    required this.unit,
    required this.displayText,
    required this.stepInterval,
    required this.primaryAccent,
    required this.secondaryAccent,
    this.badgeText,
    this.onBadgeTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 192,
      height: 192,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // خلفية دائرية زجاجية غامقة للعدّاد (3D Bezel)
          Container(
            width: 184,
            height: 184,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  const Color(0xFF0E1728).withOpacity(0.92),
                  const Color(0xFF060A12).withOpacity(0.96),
                ],
              ),
              border: Border.all(
                color: Colors.white.withOpacity(0.10),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: primaryAccent.withOpacity(0.14),
                  blurRadius: 22,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
          CustomPaint(
            size: const Size(184, 184),
            painter: _PodPainter(
              value: value,
              maxValue: maxValue,
              stepInterval: stepInterval,
              primary: primaryAccent,
              secondary: secondaryAccent,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Text(
                displayText,
                style: TextStyle(
                  fontSize: 38,
                  fontWeight: FontWeight.w800,
                  height: 1.0,
                  color: AppColors.textPrimary,
                  shadows: [
                    Shadow(color: primaryAccent.withOpacity(0.55), blurRadius: 14),
                  ],
                ),
              ),
              const SizedBox(height: 3),
              Text(
                unit,
                style: const TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                  color: AppColors.textSecondary,
                ),
              ),
              if (badgeText != null) ...[
                const SizedBox(height: 6),
                GestureDetector(
                  onTap: onBadgeTap,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                    decoration: BoxDecoration(
                      color: primaryAccent.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: primaryAccent.withOpacity(0.6)),
                    ),
                    child: Text(
                      badgeText!,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: primaryAccent,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _PodPainter extends CustomPainter {
  final double value;
  final double maxValue;
  final int stepInterval;
  final Color primary;
  final Color secondary;

  _PodPainter({
    required this.value,
    required this.maxValue,
    required this.stepInterval,
    required this.primary,
    required this.secondary,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.41;
    const startAngle = pi * 0.78;
    const sweepTotal = pi * 1.44;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepTotal,
      false,
      Paint()
        ..color = Colors.white.withOpacity(0.08)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round,
    );

    final progress = (value / maxValue).clamp(0.0, 1.0);
    if (progress > 0) {
      final activeSweep = sweepTotal * progress;
      final rect = Rect.fromCircle(center: center, radius: radius);

      final gradient = SweepGradient(
        startAngle: startAngle,
        endAngle: startAngle + sweepTotal,
        colors: [primary, primary, secondary],
        stops: const [0.0, 0.65, 1.0],
        transform: GradientRotation(startAngle - 0.1),
      );

      canvas.drawArc(
        rect,
        startAngle,
        activeSweep,
        false,
        Paint()
          ..shader = gradient.createShader(rect)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 12
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );

      canvas.drawArc(
        rect,
        startAngle,
        activeSweep,
        false,
        Paint()
          ..shader = gradient.createShader(rect)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6.5
          ..strokeCap = StrokeCap.round,
      );
    }

    final totalSteps = (maxValue / stepInterval).round();
    final tp = TextPainter(textDirection: TextDirection.ltr);

    for (int i = 0; i <= totalSteps; i++) {
      final frac = i / totalSteps;
      final angle = startAngle + sweepTotal * frac;
      final numVal = i * stepInterval;

      final p1 = Offset(
        center.dx + (radius - 11) * cos(angle),
        center.dy + (radius - 11) * sin(angle),
      );
      final p2 = Offset(
        center.dx + (radius - 6) * cos(angle),
        center.dy + (radius - 6) * sin(angle),
      );
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..color = Colors.white.withOpacity(0.45)
          ..strokeWidth = 1.4,
      );

      tp.text = TextSpan(
        text: numVal.toString(),
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          color: numVal <= value ? AppColors.textPrimary : AppColors.textSecondary,
        ),
      );
      tp.layout();
      tp.paint(
        canvas,
        Offset(
          center.dx + (radius - 21) * cos(angle) - tp.width / 2,
          center.dy + (radius - 21) * sin(angle) - tp.height / 2,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PodPainter oldDelegate) =>
      oldDelegate.value != value || oldDelegate.primary != primary;
}
