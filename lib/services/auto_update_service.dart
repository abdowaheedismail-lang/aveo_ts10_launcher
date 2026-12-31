import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AutoUpdateService {
  static const String _apiUrl =
      'https://api.github.com/repos/abdowaheedismail-lang/aveo_ts10_launcher/releases/latest';
  static const String currentVersion = '1.0.18';
  static const MethodChannel _installerChannel =
      MethodChannel('aveo_ts10/installer');

  static bool _checkedThisSession = false;
  static bool _retryScheduled = false;

  static void _scheduleRetry(BuildContext context, {bool isArabic = false}) {
    if (_checkedThisSession || _retryScheduled) return;
    _retryScheduled = true;
    Future.delayed(const Duration(seconds: 15), () {
      _retryScheduled = false;
      if (!_checkedThisSession && context.mounted) {
        checkOnStartup(context, isArabic: isArabic);
      }
    });
  }

  static Future<void> checkOnStartup(BuildContext context, {bool isArabic = false}) async {
    if (_checkedThisSession) return;
    await _performCheck(context, isArabic: isArabic, isManual: false);
  }

  static Future<void> checkManually(BuildContext context, {bool isArabic = false}) async {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 2),
        backgroundColor: const Color(0xFF1E293B),
        content: Text(isArabic ? 'جاري التحقق من التحديثات...' : 'Checking for updates...'),
      ),
    );
    await _performCheck(context, isArabic: isArabic, isManual: true);
  }

  static Future<void> _performCheck(
    BuildContext context, {
    required bool isArabic,
    required bool isManual,
  }) async {
    try {
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 12);
      final req = await client.getUrl(Uri.parse(_apiUrl));
      req.headers.set('Accept', 'application/vnd.github+json');
      req.headers.set('User-Agent', 'AveoTS10Launcher');
      final res = await req.close();
      if (res.statusCode != 200) {
        if (!isManual && context.mounted) _scheduleRetry(context, isArabic: isArabic);
        if (isManual && context.mounted) {
          _showSnack(context, isArabic ? 'تعذر الاتصال بخادم التحديثات' : 'Unable to reach update server');
        }
        return;
      }
      _checkedThisSession = true;

      final body = await res.transform(utf8.decoder).join();
      final data = jsonDecode(body) as Map<String, dynamic>;
      final rawTag = (data['tag_name'] ?? '').toString().replaceFirst('v', '').trim();
      final notes = (data['body'] ?? '').toString().trim();
      final assets = (data['assets'] as List?) ?? const [];

      if (rawTag.isEmpty || !_isNewer(rawTag, currentVersion)) {
        if (isManual && context.mounted) {
          _showSnack(
            context,
            isArabic ? 'أنت على أحدث إصدار (v$currentVersion)' : 'You are on the latest version (v$currentVersion)',
          );
        }
        return;
      }

      String? apkUrl;
      for (final a in assets) {
        if (a is Map && (a['name']?.toString().endsWith('.apk') ?? false)) {
          apkUrl = a['browser_download_url']?.toString();
          break;
        }
      }
      if (apkUrl == null || apkUrl.isEmpty || !context.mounted) {
        if (isManual && context.mounted) {
          _showSnack(context, isArabic ? 'لم يتم العثور على ملف APK' : 'No APK asset found in release');
        }
        return;
      }

      _showUpdateDialog(context, rawTag, notes, apkUrl, isArabic: isArabic);
    } catch (e) {
      if (!isManual && context.mounted) _scheduleRetry(context, isArabic: isArabic);
      if (isManual && context.mounted) {
        _showSnack(context, isArabic ? 'تحقق من اتصال الإنترنت ثم حاول مجدداً' : 'Check internet connection and try again');
      }
    }
  }

  static void _showSnack(BuildContext context, String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 3),
        backgroundColor: const Color(0xFF1E293B),
        content: Text(msg),
      ),
    );
  }

  static bool _isNewer(String remote, String local) {
    final rParts = remote.split('+').first.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final lParts = local.split('+').first.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    for (int i = 0; i < 3; i++) {
      final r = i < rParts.length ? rParts[i] : 0;
      final l = i < lParts.length ? lParts[i] : 0;
      if (r > l) return true;
      if (r < l) return false;
    }
    return false;
  }

  static void _showUpdateDialog(
    BuildContext context,
    String newVersion,
    String notes,
    String apkUrl, {
    required bool isArabic,
  }) {
    double progress = 0.0;
    bool downloading = false;
    String statusText = isArabic
        ? 'تحديث جديد متاح: v$newVersion'
        : 'New update available: v$newVersion';

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return Directionality(
          textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
          child: StatefulBuilder(
            builder: (ctx, setState) {
              Future<void> startDownload() async {
                setState(() {
                  downloading = true;
                  progress = 0.0;
                  statusText = isArabic ? 'جاري تحميل التحديث...' : 'Downloading update...';
                });
                try {
                  final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
                  final req = await client.getUrl(Uri.parse(apkUrl));
                  req.followRedirects = true;
                  req.maxRedirects = 6;
                  req.headers.set('User-Agent', 'AveoTS10Launcher');
                  final res = await req.close();
                  if (res.statusCode != 200) {
                    throw HttpException('HTTP ${res.statusCode}');
                  }
                  final total = res.contentLength;
                  final cacheDir = Directory('/data/data/com.aveo.launcher.aveo_ts10_launcher/cache'); if (!await cacheDir.exists()) { await cacheDir.create(recursive: true); }
    final tmpFile = File('${cacheDir.path}/aveo_update_$newVersion.apk');
                  if (await tmpFile.exists()) await tmpFile.delete();
                  final sink = tmpFile.openWrite();
                  int received = 0;

                  await for (final chunk in res) {
                    sink.add(chunk);
                    received += chunk.length;
                    if (total > 0 && ctx.mounted) {
                      setState(() {
                        progress = received / total;
                        final pct = (progress * 100).round();
                        statusText = isArabic ? 'جاري التحميل... $pct%' : 'Downloading... $pct%';
                      });
                    }
                  }
                  await sink.flush();
                  await sink.close();

                  if (ctx.mounted) {
                    setState(() {
                      progress = 1.0;
                      statusText = isArabic
                          ? 'تم التحميل! جاري فتح التثبيت...'
                          : 'Download complete! Opening installer...';
                    });
                  }
                  await _installerChannel.invokeMethod('installApk', {'path': tmpFile.path});
                } catch (e) {
                  if (ctx.mounted) {
                    setState(() {
                      downloading = false;
                      statusText = isArabic
                          ? 'فشل التحميل: $e'
                          : 'Download failed: $e';
                    });
                  }
                }
              }

              return AlertDialog(
                backgroundColor: const Color(0xFF0F172A),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                title: Text(
                  isArabic ? 'تحديث Aveo Drive متاح' : 'Aveo Drive Update Available',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      statusText,
                      style: const TextStyle(color: Color(0xFF38BDF8), fontWeight: FontWeight.w600),
                    ),
                    if (notes.isNotEmpty && !downloading) ...[
                      const SizedBox(height: 8),
                      Text(
                        notes,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                      ),
                    ],
                    if (downloading) ...[
                      const SizedBox(height: 14),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: progress > 0 ? progress : null,
                          minHeight: 8,
                          backgroundColor: Colors.white12,
                          valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF10B981)),
                        ),
                      ),
                    ],
                  ],
                ),
                actions: [
                  if (!downloading)
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: Text(
                        isArabic ? 'لاحقاً' : 'Later',
                        style: const TextStyle(color: Colors.white54),
                      ),
                    ),
                  if (!downloading)
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF10B981),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: startDownload,
                      child: Text(isArabic ? 'تحديث الآن' : 'Update Now'),
                    ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}



