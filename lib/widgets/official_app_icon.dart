import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../services/android_system_bridge.dart';

class OfficialAppIcon extends StatelessWidget {
  final CarShortcutApp app;
  final double size;

  const OfficialAppIcon({
    super.key,
    required this.app,
    this.size = 34,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List?>(
      future: AndroidSystemBridge.getAppRealIcon(app.androidPackage),
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (bytes != null && bytes.isNotEmpty) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(size * 0.24),
            child: Image.memory(
              bytes,
              width: size,
              height: size,
              fit: BoxFit.cover,
            ),
          );
        }
        return _buildStyledBrandBadge();
      },
    );
  }

  Widget _buildStyledBrandBadge() {
    switch (app.id) {
      case 'maps':
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(size * 0.26),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF4285F4), Color(0xFF34A853), Color(0xFFFBBC05)],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF4285F4).withValues(alpha: 0.35),
                blurRadius: 8,
              ),
            ],
          ),
          child: Center(
            child: Icon(
              Icons.location_on_rounded,
              color: Colors.white,
              size: size * 0.66,
            ),
          ),
        );

      case 'anghami':
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(size * 0.26),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF9D2BFF), Color(0xFF5A0FC8)],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF9D2BFF).withValues(alpha: 0.4),
                blurRadius: 8,
              ),
            ],
          ),
          child: Center(
            child: Icon(
              Icons.graphic_eq_rounded,
              color: Colors.white,
              size: size * 0.64,
            ),
          ),
        );

      case 'carplay':
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(size * 0.26),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF00C6FF), Color(0xFF0072FF)],
            ),
          ),
          child: Center(
            child: FaIcon(
              FontAwesomeIcons.carSide,
              color: Colors.white,
              size: size * 0.52,
            ),
          ),
        );

      case 'youtube':
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: const Color(0xFFFF0000),
            borderRadius: BorderRadius.circular(size * 0.26),
          ),
          child: Center(
            child: FaIcon(
              FontAwesomeIcons.youtube,
              color: Colors.white,
              size: size * 0.56,
            ),
          ),
        );

      case 'spotify':
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: const Color(0xFF1DB954),
            borderRadius: BorderRadius.circular(size * 0.26),
          ),
          child: Center(
            child: FaIcon(
              FontAwesomeIcons.spotify,
              color: Colors.white,
              size: size * 0.58,
            ),
          ),
        );

      case 'soundcloud':
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFF7700), Color(0xFFFF3300)],
            ),
            borderRadius: BorderRadius.circular(size * 0.26),
          ),
          child: Center(
            child: FaIcon(
              FontAwesomeIcons.soundcloud,
              color: Colors.white,
              size: size * 0.52,
            ),
          ),
        );

      case 'radio':
      default:
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(size * 0.26),
            gradient: const LinearGradient(
              colors: [Color(0xFFFF9800), Color(0xFFE65100)],
            ),
          ),
          child: Center(
            child: Icon(
              Icons.radio_rounded,
              color: Colors.white,
              size: size * 0.62,
            ),
          ),
        );
    }
  }
}
