import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../services/android_system_bridge.dart';
import '../theme/app_theme.dart';

class MiniMapCard extends StatefulWidget {
  final LatLng location;
  final double heading;
  final String streetName;
  final Color accent;
  final bool isDaytime;
  final bool isArabic;

  const MiniMapCard({
    super.key,
    required this.location,
    required this.heading,
    required this.streetName,
    required this.accent,
    required this.isDaytime,
    this.isArabic = false,
  });

  @override
  State<MiniMapCard> createState() => _MiniMapCardState();
}

class _MiniMapCardState extends State<MiniMapCard> {
  final MapController _mapController = MapController();
  double _zoom = 16.0;
  bool _followCar = true;

  @override
  void didUpdateWidget(covariant MiniMapCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_followCar && oldWidget.location != widget.location) {
      try {
        _mapController.move(widget.location, _zoom);
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    const tileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

    return Container(
      decoration: AppTheme.luxuryCard(
        accent: widget.accent,
        isDaytime: widget.isDaytime,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: ColorFiltered(
              colorFilter: widget.isDaytime
                  ? const ColorFilter.mode(Colors.transparent, BlendMode.multiply)
                  : const ColorFilter.matrix(<double>[
                      -0.85, 0, 0, 0, 235,
                      0, -0.85, 0, 0, 240,
                      0, 0, -0.80, 0, 255,
                      0, 0, 0, 1, 0,
                    ]),
              child: FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: widget.location,
                  initialZoom: _zoom,
                  onPositionChanged: (pos, hasGesture) {
                    if (hasGesture && _followCar) {
                      setState(() => _followCar = false);
                    }
                  },
                ),
                children: [
                  TileLayer(
                    urlTemplate: tileUrl,
                    userAgentPackageName: 'com.aveo.launcher.aveo_ts10_launcher',
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: widget.location,
                        width: 44,
                        height: 44,
                        child: Transform.rotate(
                          angle: widget.heading * (3.14159265 / 180),
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: widget.accent.withValues(alpha: 0.32),
                              border: Border.all(color: widget.accent, width: 2.2),
                            ),
                            child: const Icon(
                              Icons.navigation_rounded,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 10,
            top: 10,
            child: GestureDetector(
              onTap: () => AndroidSystemBridge.openNavigation(),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF070C16).withValues(alpha: 0.88),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: widget.accent.withValues(alpha: 0.5)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.map_rounded, size: 15, color: widget.accent),
                    const SizedBox(width: 6),
                    Text(widget.isArabic ? 'خرائط جوجل' : 'Google Maps',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            right: 10,
            top: 10,
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF070C16).withValues(alpha: 0.88),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    constraints: const BoxConstraints(minWidth: 34, minHeight: 32),
                    padding: EdgeInsets.zero,
                    icon: const Icon(Icons.add, size: 18, color: Colors.white),
                    onPressed: () {
                      setState(() => _zoom = (_zoom + 1.0).clamp(11.0, 18.5));
                      _mapController.move(widget.location, _zoom);
                    },
                  ),
                  Container(height: 1, width: 20, color: Colors.white12),
                  IconButton(
                    constraints: const BoxConstraints(minWidth: 34, minHeight: 32),
                    padding: EdgeInsets.zero,
                    icon: const Icon(Icons.remove, size: 18, color: Colors.white),
                    onPressed: () {
                      setState(() => _zoom = (_zoom - 1.0).clamp(11.0, 18.5));
                      _mapController.move(widget.location, _zoom);
                    },
                  ),
                  Container(height: 1, width: 20, color: Colors.white12),
                  IconButton(
                    constraints: const BoxConstraints(minWidth: 34, minHeight: 32),
                    padding: EdgeInsets.zero,
                    icon: Icon(
                      Icons.my_location_rounded,
                      size: 16,
                      color: _followCar ? widget.accent : Colors.white54,
                    ),
                    onPressed: () {
                      setState(() => _followCar = true);
                      _mapController.move(widget.location, _zoom);
                    },
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 10,
            right: 10,
            bottom: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF070C16).withValues(alpha: 0.88),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
              ),
              child: Text(
                widget.streetName,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}





