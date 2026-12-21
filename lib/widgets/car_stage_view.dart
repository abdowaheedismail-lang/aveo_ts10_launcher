import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class CarStageView extends StatelessWidget {
  final double speed;
  final double roadOffset;
  final double cloudOffset;
  final bool isDaytime;
  final bool headlightsOn;
  final bool isFullScreen;
  final AmbientPreset ambient;

  const CarStageView({
    super.key,
    required this.speed,
    required this.roadOffset,
    required this.cloudOffset,
    required this.isDaytime,
    required this.headlightsOn,
    required this.isFullScreen,
    required this.ambient,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;

        // حجم العربية نسبي لعرض الشاشة عشان تكبر تلقائياً مع الـ Stretch
        final carWidth = (w * (isFullScreen ? 0.36 : 0.48)).clamp(260.0, 460.0);
        final carHeight = carWidth * 0.56;
        final carBottomOffset = isFullScreen ? (h * 0.21) : (h * 0.13);

        return Stack(
          alignment: Alignment.center,
          children: [
            // 1. المشهد الكامل المدموج (سماء + شمس/قمر + سحب + طيور + مدينة 3D + طريق سريع)
            Positioned.fill(
              child: CustomPaint(
                painter: _StylizedMergedScenePainter(
                  roadOffset: roadOffset,
                  cloudOffset: cloudOffset,
                  isDaytime: isDaytime,
            headlightsOn: headlightsOn,
                  ambient: ambient,
                ),
              ),
            ),

            // 2. كشافات الـ LED الأمامية (تضيء الطريق قدام العربية في وضع الليل)
            if (headlightsOn)
              Positioned(
                bottom: carBottomOffset + (carHeight * 0.26),
                child: IgnorePointer(
                  child: CustomPaint(
                    size: Size(carWidth * 1.15, h * 0.26),
                    painter: _HeadlightBeamPainter(),
                  ),
                ),
              ),

            // 3. هالة الإضاءة والظل تحت العربية على الأسفلت
            Positioned(
              bottom: carBottomOffset + (carHeight * 0.04),
              child: Container(
                width: carWidth * 0.86,
                height: 30,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(100),
                  boxShadow: [
                    BoxShadow(
                      color: isDaytime
                          ? Colors.black.withOpacity(0.65)
                          : ambient.primary.withOpacity(0.60),
                      blurRadius: 30,
                      spreadRadius: 8,
                    ),
                  ],
                ),
              ),
            ),

            // 4. سيارة الـ Chevrolet Aveo بحجم كبير ومتناسق مع حارة الطريق
            Positioned(
              bottom: carBottomOffset,
              child: SizedBox(
                width: carWidth,
                height: carHeight,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: Image.asset(
                        'assets/images/car_aveo_rear.png',
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => CustomPaint(
                          painter: _AveoRearVectorPainter(
                            lightsOn: !isDaytime,
                            isDaytime: isDaytime,
            headlightsOn: headlightsOn,
                          ),
                        ),
                      ),
                    ),
                    // توهج الفوانيس الخلفية الحمراء في وضع الليل
                    if (headlightsOn)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: _TaillightGlowOverlayPainter(),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _StylizedMergedScenePainter extends CustomPainter {
  final double roadOffset;
  final double cloudOffset;
  final bool isDaytime;
  final bool headlightsOn;
  final AmbientPreset ambient;

  _StylizedMergedScenePainter({
    required this.roadOffset,
    required this.cloudOffset,
    required this.isDaytime,
    required this.headlightsOn,
    required this.ambient,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final horizonY = size.height * 0.43;
    final centerX = size.width * 0.5;
    final skyRect = Rect.fromLTWH(0, 0, size.width, horizonY + 10);

    // 1. السماء المتدرجة بأسلوب 3D Stylized
    canvas.drawRect(
      skyRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDaytime
              ? const [
                  Color(0xFF0B4F9F),
                  Color(0xFF2185D5),
                  Color(0xFF6EC6FF),
                  Color(0xFFB3E5FC),
                ]
              : [
                  const Color(0xFF030712),
                  const Color(0xFF091326),
                  Color.lerp(const Color(0xFF0F2342), ambient.primary, 0.22)!,
                ],
        ).createShader(skyRect),
    );

    if (isDaytime) {
      // الشمس المشرقة مع هالة دافئة
      final sunPos = Offset(size.width * 0.78, horizonY * 0.30);
      canvas.drawCircle(
        sunPos,
        64,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFFFF59D).withOpacity(0.75),
              const Color(0xFFFFEE58).withOpacity(0.18),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: sunPos, radius: 64)),
      );
      canvas.drawCircle(sunPos, 18, Paint()..color = const Color(0xFFFFFDE7));

      // سحب Stylized ناعمة متحركة
      _drawCartoonCloud(
        canvas,
        Offset(((size.width * 0.20 + cloudOffset * size.width) % (size.width + 200)) - 100,
            horizonY * 0.32),
        1.1,
        true,
      );
      _drawCartoonCloud(
        canvas,
        Offset(((size.width * 0.58 + cloudOffset * size.width * 0.6) % (size.width + 200)) - 100,
            horizonY * 0.50),
        0.82,
        true,
      );

      // طيور متحركة في الأفق
      final birdX = (cloudOffset * size.width * 1.1) % size.width;
      _drawBird(canvas, Offset((size.width * 0.35 + birdX) % size.width, horizonY * 0.25), 7);
      _drawBird(canvas, Offset((size.width * 0.39 + birdX) % size.width, horizonY * 0.31), 5.5);
      _drawBird(canvas, Offset((size.width * 0.32 + birdX) % size.width, horizonY * 0.33), 5);
    } else {
      // قمر ليلي وهالة نجوم
      final moonPos = Offset(size.width * 0.78, horizonY * 0.30);
      canvas.drawCircle(
        moonPos,
        52,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFE0F7FA).withOpacity(0.30),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: moonPos, radius: 52)),
      );
      canvas.drawCircle(moonPos, 17, Paint()..color = const Color(0xFFF8FAFC));
      canvas.drawCircle(
          moonPos + const Offset(6, -4),
          14,
          Paint()..color = const Color(0xFF091326).withOpacity(0.85));

      for (int i = 0; i < 30; i++) {
        final sx = (i * 71.0 + 17) % size.width;
        final sy = (i * 29.0 + 13) % (horizonY * 0.75);
        canvas.drawCircle(
          Offset(sx, sy),
          (i % 3 == 0) ? 1.5 : 0.9,
          Paint()..color = Colors.white.withOpacity(i % 2 == 0 ? 0.85 : 0.4),
        );
      }

      _drawCartoonCloud(
        canvas,
        Offset(((size.width * 0.30 + cloudOffset * size.width) % (size.width + 200)) - 100,
            horizonY * 0.38),
        1.0,
        false,
      );
    }

    // 2. أفق المدينة الـ 3D Stylized (تلال بعيدة + أبراج ومباني بأضواء شبابيك مدموجة في الأفق)
    _drawStylizedCityAndHills(canvas, size, horizonY, isDaytime, ambient);

    // 3. الأسفلت المنظوري (يدوب بنعومة مع خط الأفق)
    final roadRect = Rect.fromLTWH(0, horizonY, size.width, size.height - horizonY);
    canvas.drawRect(
      roadRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDaytime
              ? const [Color(0xFF334155), Color(0xFF1E293B), Color(0xFF0F172A)]
              : const [Color(0xFF0B1324), Color(0xFF060B14), Color(0xFF03060C)],
        ).createShader(roadRect),
    );

    // خط ضبابي مدموج عند الأفق لمنع أي فصلة حادة
    canvas.drawRect(
      Rect.fromLTWH(0, horizonY - 12, size.width, 24),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            (isDaytime ? const Color(0xFF90CAF9) : ambient.primary).withOpacity(0.35),
            Colors.transparent,
          ],
        ).createShader(Rect.fromLTWH(0, horizonY - 12, size.width, 24)),
    );

    // حواف الطريق الجانبية المضيئة
    final railPaint = Paint()
      ..color = isDaytime
          ? Colors.white.withOpacity(0.80)
          : ambient.primary.withOpacity(0.85)
      ..strokeWidth = 3.0;

    canvas.drawLine(
      Offset(centerX - 65, horizonY),
      Offset(size.width * 0.03, size.height),
      railPaint,
    );
    canvas.drawLine(
      Offset(centerX + 65, horizonY),
      Offset(size.width * 0.97, size.height),
      railPaint,
    );

    // خطوط الحارات البيضاء المتحركة
    final dashPaint = Paint()
      ..color = Colors.white.withOpacity(isDaytime ? 0.85 : 0.55)
      ..strokeCap = StrokeCap.round;

    const dashCount = 7;
    for (int i = 0; i < dashCount; i++) {
      final t = ((i + roadOffset) / dashCount);
      final pT = t * t;
      final y1 = horizonY + (size.height - horizonY) * pT;
      final y2 = y1 + (22 * pT) + 2;

      dashPaint.strokeWidth = (1.5 + pT * 4.2);
      final spread1 = 26 + pT * (size.width * 0.25);
      final spread2 = 26 + ((t + 0.05) * (t + 0.05)) * (size.width * 0.25);

      canvas.drawLine(
        Offset(centerX - spread1, y1),
        Offset(centerX - spread2, y2.clamp(horizonY, size.height)),
        dashPaint,
      );
      canvas.drawLine(
        Offset(centerX + spread1, y1),
        Offset(centerX + spread2, y2.clamp(horizonY, size.height)),
        dashPaint,
      );
    }
  }

  void _drawStylizedCityAndHills(
      Canvas canvas, Size size, double horizonY, bool day, AmbientPreset ambient) {
    // تلال خلفية ناعمة
    final hillPath = Path()..moveTo(0, horizonY);
    for (double x = 0; x <= size.width; x += 20) {
      final hillH = 14 + sin(x * 0.012) * 8 + cos(x * 0.025) * 5;
      hillPath.lineTo(x, horizonY - hillH);
    }
    hillPath
      ..lineTo(size.width, horizonY)
      ..close();

    canvas.drawPath(
      hillPath,
      Paint()
        ..color = day
            ? const Color(0xFF4776A8).withOpacity(0.55)
            : const Color(0xFF0D1B33),
    );

    // مباني وأبراج Stylized في وسط الأفق (تظهر بحجم أصغر في المنتصف لعمق المنظور)
    final buildings = [
      (0.18, 16.0, 22.0),
      (0.22, 24.0, 18.0),
      (0.26, 14.0, 20.0),
      (0.32, 30.0, 16.0),
      (0.35, 22.0, 22.0),
      (0.39, 36.0, 18.0),
      (0.43, 26.0, 20.0),
      (0.56, 28.0, 18.0),
      (0.60, 38.0, 16.0),
      (0.64, 20.0, 22.0),
      (0.69, 32.0, 18.0),
      (0.73, 18.0, 24.0),
      (0.78, 24.0, 18.0),
    ];

    final bPaint = Paint()
      ..color = day ? const Color(0xFF284B70) : const Color(0xFF070E1C);
    final winPaint = Paint()
      ..color = day
          ? Colors.white.withOpacity(0.35)
          : const Color(0xFFFFD54F).withOpacity(0.65);

    for (final b in buildings) {
      final bx = size.width * b.$1;
      final bh = b.$2;
      final bw = b.$3;
      final rect = Rect.fromLTWH(bx, horizonY - bh, bw, bh);
      canvas.drawRRect(
        RRect.fromRectAndCorners(rect,
            topLeft: const Radius.circular(2), topRight: const Radius.circular(2)),
        bPaint,
      );

      // شبابيك صغيرة مضيئة في المباني
      for (double wy = horizonY - bh + 4; wy < horizonY - 4; wy += 6) {
        for (double wx = bx + 3; wx < bx + bw - 4; wx += 5) {
          canvas.drawRect(Rect.fromLTWH(wx, wy, 2.2, 2.8), winPaint);
        }
      }
    }
  }

  void _drawCartoonCloud(Canvas canvas, Offset center, double scale, bool day) {
    final shadowPaint = Paint()
      ..color = day
          ? const Color(0xFF90CAF9).withOpacity(0.75)
          : const Color(0xFF1E293B).withOpacity(0.55);
    final bodyPaint = Paint()
      ..color = day
          ? Colors.white.withOpacity(0.95)
          : const Color(0xFF334155).withOpacity(0.50);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: center + Offset(0, 7 * scale),
            width: 86 * scale,
            height: 18 * scale),
        Radius.circular(10 * scale),
      ),
      shadowPaint,
    );
    canvas.drawCircle(center + Offset(-20 * scale, 1 * scale), 14 * scale, bodyPaint);
    canvas.drawCircle(center + Offset(-2 * scale, -5 * scale), 19 * scale, bodyPaint);
    canvas.drawCircle(center + Offset(17 * scale, -1 * scale), 15 * scale, bodyPaint);
    canvas.drawCircle(center + Offset(28 * scale, 3 * scale), 11 * scale, bodyPaint);
  }

  void _drawBird(Canvas canvas, Offset pos, double wingSpan) {
    final birdPaint = Paint()
      ..color = const Color(0xFF0D253F).withOpacity(0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(pos.dx - wingSpan, pos.dy)
      ..quadraticBezierTo(pos.dx - wingSpan * 0.4, pos.dy - wingSpan * 0.6, pos.dx, pos.dy)
      ..quadraticBezierTo(pos.dx + wingSpan * 0.4, pos.dy - wingSpan * 0.6, pos.dx + wingSpan, pos.dy);

    canvas.drawPath(path, birdPaint);
  }

  @override
  bool shouldRepaint(covariant _StylizedMergedScenePainter oldDelegate) =>
      oldDelegate.roadOffset != roadOffset ||
      oldDelegate.cloudOffset != cloudOffset ||
      oldDelegate.isDaytime != isDaytime || oldDelegate.headlightsOn != headlightsOn ||
      oldDelegate.ambient != ambient;
}

class _TaillightGlowOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final glowPaint = Paint()
      ..color = const Color(0xFFFF1744).withOpacity(0.72)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14);

    canvas.drawCircle(Offset(size.width * 0.31, size.height * 0.52), 14, glowPaint);
    canvas.drawCircle(Offset(size.width * 0.69, size.height * 0.52), 14, glowPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _HeadlightBeamPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final leftBeam = Path()
      ..moveTo(size.width * 0.36, size.height * 0.82)
      ..lineTo(size.width * 0.24, size.height * 0.05)
      ..lineTo(size.width * 0.44, size.height * 0.05)
      ..close();

    final rightBeam = Path()
      ..moveTo(size.width * 0.64, size.height * 0.82)
      ..lineTo(size.width * 0.56, size.height * 0.05)
      ..lineTo(size.width * 0.76, size.height * 0.05)
      ..close();

    final beamPaint = Paint()
      ..blendMode = BlendMode.screen
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18)
      ..shader = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [
          const Color(0xFF80D8FF).withValues(alpha: 0.28),
          const Color(0xFF00E5FF).withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(leftBeam, beamPaint);
    canvas.drawPath(rightBeam, beamPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _AveoRearVectorPainter extends CustomPainter {
  final bool lightsOn;
  final bool isDaytime;
  final bool headlightsOn;

  _AveoRearVectorPainter({required this.lightsOn, required this.isDaytime, required this.headlightsOn});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(w * 0.5, h * 0.88), width: w * 0.80, height: 16),
      Paint()..color = Colors.black.withOpacity(0.75),
    );

    final tirePaint = Paint()..color = const Color(0xFF0B0E14);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.14, h * 0.66, w * 0.12, h * 0.22),
        const Radius.circular(6),
      ),
      tirePaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.74, h * 0.66, w * 0.12, h * 0.22),
        const Radius.circular(6),
      ),
      tirePaint,
    );

    final bodyPath = Path()
      ..moveTo(w * 0.24, h * 0.24)
      ..lineTo(w * 0.76, h * 0.24)
      ..lineTo(w * 0.86, h * 0.48)
      ..lineTo(w * 0.88, h * 0.76)
      ..lineTo(w * 0.12, h * 0.76)
      ..lineTo(w * 0.14, h * 0.48)
      ..close();

    canvas.drawPath(
      bodyPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDaytime
              ? const [Color(0xFFF8FAFC), Color(0xFFCBD5E1), Color(0xFF64748B)]
              : const [Color(0xFFD8E1EB), Color(0xFF8C9BAE), Color(0xFF475569)],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    final glassPath = Path()
      ..moveTo(w * 0.27, h * 0.27)
      ..lineTo(w * 0.73, h * 0.27)
      ..lineTo(w * 0.79, h * 0.44)
      ..lineTo(w * 0.21, h * 0.44)
      ..close();
    canvas.drawPath(glassPath, Paint()..color = const Color(0xFF0F172A));

    final leftTail = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.15, h * 0.49, w * 0.16, h * 0.11),
      const Radius.circular(5),
    );
    final rightTail = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.69, h * 0.49, w * 0.16, h * 0.11),
      const Radius.circular(5),
    );

    if (lightsOn) {
      final glowPaint = Paint()
        ..color = const Color(0xFFFF1744).withOpacity(0.85)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
      canvas.drawRRect(leftTail.inflate(4), glowPaint);
      canvas.drawRRect(rightTail.inflate(4), glowPaint);
    }

    final tailPaint = Paint()
      ..color = lightsOn ? const Color(0xFFFF1744) : const Color(0xFF991B1B);
    canvas.drawRRect(leftTail, tailPaint);
    canvas.drawRRect(rightTail, tailPaint);

    if (lightsOn) {
      final ledCore = Paint()..color = const Color(0xFFFF8A80);
      canvas.drawRRect(leftTail.deflate(3.5), ledCore);
      canvas.drawRRect(rightTail.deflate(3.5), ledCore);
    }

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(w * 0.5, h * 0.53), width: 16, height: 6),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFFFFD54F),
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.24, h * 0.70, w * 0.52, h * 0.06),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFF1E293B),
    );
  }

  @override
  bool shouldRepaint(covariant _AveoRearVectorPainter oldDelegate) =>
      oldDelegate.lightsOn != lightsOn || oldDelegate.isDaytime != isDaytime || oldDelegate.headlightsOn != headlightsOn;
}






