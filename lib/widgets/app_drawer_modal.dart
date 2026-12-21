import 'package:flutter/material.dart';

import '../services/ts10_launcher_service.dart';
import '../state/launcher_controller.dart';
import '../theme/launcher_theme.dart';
import 'glass_card.dart';

/// Smooth modal app drawer showing all installed Android apps (or preview
/// TS10 head-unit apps on desktop/web), sorted alphabetically with search.
Future<void> showAppDrawerModal(
  BuildContext context,
  LauncherController controller,
) async {
  // Trigger a fresh read when opening on Android in case apps changed.
  controller.refreshApps();

  await showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'App Drawer',
    barrierColor: Colors.black.withValues(alpha: 0.74),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (dialogContext, _, _) {
      return _AppDrawerDialog(controller: controller);
    },
    transitionBuilder: (_, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _AppDrawerDialog extends StatefulWidget {
  const _AppDrawerDialog({required this.controller});

  final LauncherController controller;

  @override
  State<_AppDrawerDialog> createState() => _AppDrawerDialogState();
}

class _AppDrawerDialogState extends State<_AppDrawerDialog> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final accent = widget.controller.accentColor;
        final apps = widget.controller.apps.where((app) {
          if (_query.isEmpty) return true;
          final q = _query.toLowerCase();
          return app.name.toLowerCase().contains(q) ||
              app.packageName.toLowerCase().contains(q);
        }).toList();

        return Center(
          child: Material(
            color: Colors.transparent,
            child: SizedBox(
              width: MediaQuery.of(context).size.width * 0.84,
              height: MediaQuery.of(context).size.height * 0.86,
              child: GlassCard(
                padding: const EdgeInsets.all(20),
                borderRadius: 26,
                accentGlow: accent,
                child: Column(
                  children: [
                    // Header row: Title + Search Bar + Close button
                    Row(
                      children: [
                        Icon(Icons.apps_rounded, color: accent, size: 26),
                        const SizedBox(width: 10),
                        Text(
                          'ALL APPS',
                          style: LauncherTypography.display(
                            size: 20,
                            weight: FontWeight.w700,
                            letterSpacing: 1.4,
                          ),
                        ),
                        if (!Ts10LauncherService.isAndroidDevice) ...[
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: LauncherColors.amber.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: LauncherColors.amber.withValues(alpha: 0.5),
                              ),
                            ),
                            child: Text(
                              'TS10 PREVIEW LIST',
                              style: LauncherTypography.heading(
                                size: 11,
                                weight: FontWeight.w700,
                                color: LauncherColors.amber,
                              ),
                            ),
                          ),
                        ],
                        const Spacer(),
                        SizedBox(
                          width: 300,
                          height: 44,
                          child: TextField(
                            controller: _searchController,
                            onChanged: (value) => setState(() => _query = value),
                            style: LauncherTypography.body(
                              size: 15,
                              color: LauncherColors.textPrimary,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Search apps...',
                              hintStyle: LauncherTypography.body(
                                size: 14,
                                color: LauncherColors.textMuted,
                              ),
                              prefixIcon: Icon(
                                Icons.search_rounded,
                                color: accent,
                                size: 20,
                              ),
                              suffixIcon: _query.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(
                                        Icons.close_rounded,
                                        size: 18,
                                      ),
                                      color: LauncherColors.textSecondary,
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() => _query = '');
                                      },
                                    )
                                  : null,
                              filled: true,
                              fillColor: LauncherColors.background,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 0,
                                horizontal: 12,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                  color: LauncherColors.cardBorder,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                  color: LauncherColors.cardBorder,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(color: accent),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        InkWell(
                          onTap: () => Navigator.of(context).pop(),
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: LauncherColors.cardSurfaceElevated,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: LauncherColors.cardBorder,
                              ),
                            ),
                            child: const Icon(
                              Icons.close_rounded,
                              color: LauncherColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Grid of installed apps
                    Expanded(
                      child: widget.controller.isLoadingApps && apps.isEmpty
                          ? Center(
                              child: CircularProgressIndicator(color: accent),
                            )
                          : apps.isEmpty
                              ? Center(
                                  child: Text(
                                    'No matching apps found',
                                    style: LauncherTypography.heading(
                                      size: 18,
                                      color: LauncherColors.textSecondary,
                                    ),
                                  ),
                                )
                              : GridView.builder(
                                  itemCount: apps.length,
                                  gridDelegate:
                                      const SliverGridDelegateWithMaxCrossAxisExtent(
                                    maxCrossAxisExtent: 156,
                                    mainAxisSpacing: 14,
                                    crossAxisSpacing: 14,
                                    childAspectRatio: 0.98,
                                  ),
                                  itemBuilder: (context, index) {
                                    final app = apps[index];
                                    return _AppGridTile(
                                      app: app,
                                      accentColor: accent,
                                      onTap: () async {
                                        Navigator.of(context).pop();
                                        await widget.controller.launchApp(app);
                                      },
                                    );
                                  },
                                ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AppGridTile extends StatelessWidget {
  const _AppGridTile({
    required this.app,
    required this.accentColor,
    required this.onTap,
  });

  final LauncherAppEntry app;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tileColor = app.accentColor ?? accentColor;

    return Material(
      color: LauncherColors.cardSurfaceElevated.withValues(alpha: 0.72),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: LauncherColors.cardBorder),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (app.iconBytes != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.memory(
                    app.iconBytes!,
                    width: 60,
                    height: 60,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => _FallbackAppIcon(
                      icon: app.fallbackIcon,
                      color: tileColor,
                    ),
                  ),
                )
              else
                _FallbackAppIcon(
                  icon: app.fallbackIcon,
                  color: tileColor,
                ),
              const SizedBox(height: 10),
              Text(
                app.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: LauncherTypography.heading(
                  size: 14,
                  weight: FontWeight.w600,
                  color: LauncherColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FallbackAppIcon extends StatelessWidget {
  const _FallbackAppIcon({
    required this.icon,
    required this.color,
  });

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 60,
      height: 60,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Icon(icon, size: 32, color: color),
    );
  }
}
