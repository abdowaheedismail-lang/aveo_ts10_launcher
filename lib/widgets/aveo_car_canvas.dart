import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/launcher_theme.dart';

class AveoCarCanvas extends StatefulWidget {
  const AveoCarCanvas({
    super.key,
    required this.speedKmh,
    required this.accentColor,
    required this.secondaryAccent,
  });

  final double speedKmh;
  final Color accentColor;
  final Color secondaryAccent;

  @override
  State<AveoCarCanvas> createState() => _AveoCarCanvasState();
}

class _AveoCarCanvasState extends State<AveoCarCanvas>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _lastElapsed = Duration.zero;
  double _roadPhase = 0.0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      final dt = (elapsed - _lastElapsed).inMicroseconds / 1000000.0;
      _lastElapsed = elapsed;
      if (dt <= 0 || dt > 0.2) return;

      final speed = widget.speedKmh.clamp(0.0, 180.0);
      final velocity = 0.16 + (speed / 160.0) * 4.2;
      setState(() {
        _roadPhase = (_roadPhase + dt * velocity) % 1.0;
      });
    });
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final speedFactor = (widget.speedKmh / 160.0).clamp(0.0, 1.0);

    return Stack(
      fit: StackFit.expand,
      children: [
        // 1. Animated Neon Highway + Underglow Layer
        CustomPaint(
          painter: _NeonHighwayPainter(
            speedKmh: widget.speedKmh,
            roadPhase: _roadPhase,
            accentColor: widget.accentColor,
            secondaryAccent: widget.secondaryAccent,
          ),
        ),

        // 2. Transparent Extracted Chevrolet Aveo Image (assets/images/aveo_car.png)
        Center(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 2, 14, 6),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Dynamic LED ground shadow & neon underglow beneath tires
                Positioned(
                  bottom: 6,
                  child: Container(
                    width: 280,
                    height: 26,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(100),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.85),
                          blurRadius: 18,
                          spreadRadius: 4,
                        ),
                        BoxShadow(
                          color: widget.accentColor.withValues(
                            alpha: 0.35 + speedFactor * 0.35,
                          ),
                          blurRadius: 28,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                  ),
                ),

                // Real transparent Aveo PNG asset
                Image.asset(
                  'assets/images/aveo_car.png',
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: widget.accentColor.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.directions_car_filled_rounded,
                          size: 46,
                          color: widget.accentColor,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Place aveo_car.png in assets/images/',
                          style: LauncherTypography.heading(
                            size: 13,
                            color: LauncherColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // 3. Top-left glowing Chevrolet Bowtie + Aveo emblem badge
        Positioned(
          top: 8,
          left: 10,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFF0E1626).withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFFF5B041).withValues(alpha: 0.55),
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFF5B041).withValues(alpha: 0.2),
                  blurRadius: 12,
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CustomPaint(
                  size: const Size(22, 10),
                  painter: _ChevyBowtiePainter(),
                ),
                const SizedBox(width: 7),
                Text(
                  'AVEO',
                  style: LauncherTypography.display(
                    size: 11,
                    weight: FontWeight.w800,
                    color: LauncherColors.textPrimary,
                    letterSpacing: 1.6,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ChevyBowtiePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * 0.04, h * 0.32)
      ..lineTo(w * 0.34, h * 0.32)
      ..lineTo(w * 0.34, h * 0.12)
      ..lineTo(w * 0.66, h * 0.12)
      ..lineTo(w * 0.66, h * 0.32)
      ..lineTo(w * 0.96, h * 0.32)
      ..lineTo(w * 0.90, h * 0.68)
      ..lineTo(w * 0.66, h * 0.68)
      ..lineTo(w * 0.66, h * 0.88)
      ..lineTo(w * 0.34, h * 0.88)
      ..lineTo(w * 0.34, h * 0.68)
      ..lineTo(w * 0.00, h * 0.68)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFD56B), Color(0xFFD98A1C)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = Colors.white.withValues(alpha: 0.7),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _NeonHighwayPainter extends CustomPainter {
  _NeonHighwayPainter({
    required this.speedKmh,
    required this.roadPhase,
    required this.accentColor,
    required this.secondaryAccent,
  });

  final double speedKmh;
  final double roadPhase;
  final Color accentColor;
  final Color secondaryAccent;

  @override
  void paint(Canvas canvas, Size size) {
    final speedFactor = (speedKmh / 160.0).clamp(0.0, 1.0);
    final horizonY = size.height * 0.34;
    final bottomY = size.height * 0.99;
    final vanishX = size.width * 0.72;

    // Luminous studio halo behind car
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0.05, 0.05),
          radius: 0.9,
          colors: [
            accentColor.withValues(alpha: 0.24 + speedFactor * 0.16),
            secondaryAccent.withValues(alpha: 0.08),
            Colors.transparent,
          ],
        ).createShader(Offset.zero & size),
    );

    // Asphalt highway trapezoid
    final roadPath = Path()
      ..moveTo(vanishX - size.width * 0.14, horizonY)
      ..lineTo(vanishX + size.width * 0.18, horizonY)
      ..lineTo(size.width * 0.99, bottomY)
      ..lineTo(size.width * 0.01, bottomY)
      ..close();

    canvas.drawPath(
      roadPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFF1B2B4B).withValues(alpha: 0.25),
            const Color(0xFF13203A).withValues(alpha: 0.85),
            const Color(0xFF0A1222).withValues(alpha: 0.95),
          ],
        ).createShader(Rect.fromLTRB(0, horizonY, size.width, bottomY)),
    );

    // Neon LED side edge rails
    final leftRailStart = Offset(vanishX - size.width * 0.14, horizonY);
    final leftRailEnd = Offset(size.width * 0.03, bottomY);
    final rightRailStart = Offset(vanishX + size.width * 0.18, horizonY);
    final rightRailEnd = Offset(size.width * 0.97, bottomY);

    final glowPaint = Paint()
      ..strokeWidth = 6.0
      ..color = accentColor.withValues(alpha: 0.35 + speedFactor * 0.35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);

    final corePaint = Paint()
      ..strokeWidth = 2.0
      ..color = Colors.white.withValues(alpha: 0.75);

    canvas.drawLine(leftRailStart, leftRailEnd, glowPaint);
    canvas.drawLine(rightRailStart, rightRailEnd, glowPaint);
    canvas.drawLine(leftRailStart, leftRailEnd, corePaint);
    canvas.drawLine(rightRailStart, rightRailEnd, corePaint);

    // Animated speed light streaks along the road
    const dashCount = 6;
    final roadCenterBottom = size.width * 0.48;
    for (int i = 0; i < dashCount; i++) {
      final rawT = (i / dashCount + roadPhase) % 1.0;
      final t1 = math.pow(rawT, 1.85).toDouble();
      final t2 = math.pow((rawT + 0.09).clamp(0.0, 1.0), 1.85).toDouble();
      if (t2 <= t1) continue;

      final y1 = horizonY + (bottomY - horizonY) * t1;
      final y2 = horizonY + (bottomY - horizonY) * t2;
      final x1 = vanishX + (roadCenterBottom - vanishX) * t1;
      final x2 = vanishX + (roadCenterBottom - vanishX) * t2;

      canvas.drawLine(
        Offset(x1, y1),
        Offset(x2, y2),
        Paint()
          ..color = accentColor.withValues(
            alpha: (math.sin(rawT * math.pi) * (0.45 + speedFactor * 0.5))
                .clamp(0.0, 0.95),
          )
          ..strokeWidth = 1.6 + t1 * 3.0
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _NeonHighwayPainter oldDelegate) {
    return oldDelegate.speedKmh != speedKmh ||
        oldDelegate.roadPhase != roadPhase ||
        oldDelegate.accentColor != accentColor;
  }
}
