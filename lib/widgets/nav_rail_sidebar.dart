import 'dart:async';
import 'package:flutter/material.dart';
import '../services/android_system_bridge.dart';
import '../theme/app_theme.dart';

class NavRailSidebar extends StatefulWidget {
  final int selectedIndex;
  final Color accent;
  final ValueChanged<int> onSelect;

  const NavRailSidebar({
    super.key,
    required this.selectedIndex,
    required this.accent,
    required this.onSelect,
  });

  @override
  State<NavRailSidebar> createState() => _NavRailSidebarState();
}

class _NavRailSidebarState extends State<NavRailSidebar> {
  late DateTime _now;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hour = _now.hour > 12 ? _now.hour - 12 : (_now.hour == 0 ? 12 : _now.hour);
    final min = _now.minute.toString().padLeft(2, '0');
    final period = _now.hour >= 12 ? 'PM' : 'AM';

    final items = [
      (Icons.home_rounded, 'Home'),
      (Icons.map_rounded, 'Maps'),
      (Icons.music_note_rounded, 'Media'),
      (Icons.phone_rounded, 'Phone'),
      (Icons.apps_rounded, 'Apps'),
      (Icons.settings_rounded, 'Settings'),
    ];

    return Container(
      width: 88,
      decoration: BoxDecoration(
        color: const Color(0xFF070B14),
        border: Border(
          right: BorderSide(color: Colors.white.withOpacity(0.07), width: 1),
        ),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          // الضغط على الساعة يفتح إعدادات الوقت والتاريخ لمزامنتها مع الشبكة أو السيارة
          InkWell(
            onTap: () => AndroidSystemBridge.openDateTimeSettings(),
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Column(
                children: [
                  Text(
                    '$hour:$min',
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    period,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: widget.accent,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Divider(color: Colors.white.withOpacity(0.08), indent: 18, endIndent: 18),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(items.length, (index) {
                final isSelected = widget.selectedIndex == index;
                return InkWell(
                  onTap: () => widget.onSelect(index),
                  child: Container(
                    height: 58,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: isSelected
                          ? LinearGradient(
                              colors: [
                                widget.accent.withOpacity(0.24),
                                Colors.transparent,
                              ],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            )
                          : null,
                      border: isSelected
                          ? Border(
                              left: BorderSide(color: widget.accent, width: 3.5),
                            )
                          : null,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          items[index].$1,
                          size: 23,
                          color: isSelected
                              ? widget.accent
                              : AppColors.textSecondary,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          items[index].$2,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isSelected
                                ? AppColors.textPrimary
                                : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
