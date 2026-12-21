import 'dart:math';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../services/android_system_bridge.dart';

class BrandAppIcon extends StatelessWidget {
  final String appType;
  final double size;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool showLabel;

  const BrandAppIcon({
    super.key,
    required this.appType,
    required this.onTap,
    this.onLongPress,
    this.size = 42,
    this.showLabel = false,
  });

  @override
  Widget build(BuildContext context) {
    final appInfo = AndroidSystemBridge.getAppById(appType);
    Widget iconWidget;
    BoxDecoration boxDeco;

    switch (appType) {
      case 'maps':
        boxDeco = BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(size * 0.28),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.35),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        );
        iconWidget = ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFEA4335),
              Color(0xFFFBBC05),
              Color(0xFF34A853),
              Color(0xFF4285F4),
            ],
          ).createShader(bounds),
          child: Icon(Icons.location_on_rounded,
              color: Colors.white, size: size * 0.65),
        );
        break;

      case 'carplay':
        boxDeco = BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF00C6FF), Color(0xFF0072FF)],
          ),
          borderRadius: BorderRadius.circular(size * 0.28),
          border: Border.all(color: Colors.white30, width: 1),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0072FF).withOpacity(0.45),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        );
        iconWidget = Icon(Icons.directions_car_filled_rounded,
            color: Colors.white, size: size * 0.56);
        break;

      case 'anghami':
        boxDeco = BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF8E24AA), Color(0xFF311B92)],
          ),
          borderRadius: BorderRadius.circular(size * 0.28),
          border: Border.all(color: Colors.white24, width: 1),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF8E24AA).withOpacity(0.45),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        );
        iconWidget = CustomPaint(
          size: Size(size * 0.62, size * 0.62),
          painter: _OfficialAnghamiSwirlPainter(),
        );
        break;

      case 'youtube':
        boxDeco = BoxDecoration(
          color: const Color(0xFFFF0000),
          borderRadius: BorderRadius.circular(size * 0.28),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFF0000).withOpacity(0.45),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        );
        iconWidget = FaIcon(FontAwesomeIcons.play,
            color: Colors.white, size: size * 0.42);
        break;

      case 'spotify':
        boxDeco = BoxDecoration(
          color: const Color(0xFF1DB954),
          borderRadius: BorderRadius.circular(size * 0.28),
        );
        iconWidget = FaIcon(FontAwesomeIcons.spotify,
            color: Colors.white, size: size * 0.54);
        break;

      case 'soundcloud':
        boxDeco = BoxDecoration(
          color: const Color(0xFFFF5500),
          borderRadius: BorderRadius.circular(size * 0.28),
        );
        iconWidget = FaIcon(FontAwesomeIcons.soundcloud,
            color: Colors.white, size: size * 0.48);
        break;

      case 'radio':
      default:
        boxDeco = BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0284C7), Color(0xFF0F172A)],
          ),
          borderRadius: BorderRadius.circular(size * 0.28),
          border: Border.all(color: const Color(0xFF38BDF8), width: 1),
        );
        iconWidget = Icon(Icons.radio_rounded,
            color: Colors.white, size: size * 0.52);
        break;
    }

    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: size,
            height: size,
            decoration: boxDeco,
            child: Center(child: iconWidget),
          ),
          if (showLabel) ...[
            const SizedBox(height: 4),
            Text(
              appInfo.name,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _OfficialAnghamiSwirlPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final maxR = size.width * 0.44;
    final spiralPath = Path();
    const turns = 2.2;
    const points = 80;

    for (int i = 0; i <= points; i++) {
      final t = i / points;
      final angle = t * turns * 2 * pi;
      final radius = maxR * (0.18 + 0.82 * t);
      final x = center.dx + radius * cos(angle);
      final y = center.dy + radius * sin(angle);
      if (i == 0) {
        spiralPath.moveTo(x, y);
      } else {
        spiralPath.lineTo(x, y);
      }
    }

    canvas.drawPath(
      spiralPath,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.12
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
