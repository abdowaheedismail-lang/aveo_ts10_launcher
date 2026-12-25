import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AutoUpdateService {
  static const String _apiUrl =
      'https://api.github.com/repos/abdowaheedismail-lang/aveo_ts10_launcher/releases/latest';
  static const String currentVersion = '1.0.11';
  static const MethodChannel _installerChannel =
      MethodChannel('aveo_ts10/installer');

  static bool _checkedThisSession = false;
  static bool _retryScheduled = false;

  static void _scheduleRetry(BuildContext context) {
    if (_checkedThisSession || _retryScheduled) return;
    _retryScheduled = true;
    Future.delayed(const Duration(seconds: 15), () {
      _retryScheduled = false;
      if (!_checkedThisSession && context.mounted) {
        checkOnStartup(context);
      }
    });
  }

  static Future<void> checkOnStartup(BuildContext context) async {
    if (_checkedThisSession) return;

    try {
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
      final req = await client.getUrl(Uri.parse(_apiUrl));
      req.headers.set('Accept', 'application/vnd.github+json');
      req.headers.set('User-Agent', 'AveoTS10Launcher');
      final res = await req.close();
      if (res.statusCode != 200) {
        if (context.mounted) _scheduleRetry(context);
        return;
      }
      _checkedThisSession = true;

      final body = await res.transform(utf8.decoder).join();
      final data = jsonDecode(body) as Map<String, dynamic>;
      final rawTag = (data['tag_name'] ?? '').toString().replaceFirst('v', '').trim();
      final notes = (data['body'] ?? '').toString().trim();
      final assets = (data['assets'] as List?) ?? const [];

      if (rawTag.isEmpty || !_isNewer(rawTag, currentVersion)) return;

      String? apkUrl;
      for (final a in assets) {
        if (a is Map && (a['name']?.toString().endsWith('.apk') ?? false)) {
          apkUrl = a['browser_download_url']?.toString();
          break;
        }
      }
      if (apkUrl == null || apkUrl.isEmpty || !context.mounted) return;

      _showUpdateDialog(context, rawTag, notes, apkUrl);
    } catch (_) {
      if (context.mounted) _scheduleRetry(context);
    }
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
    String apkUrl,
  ) {
    double progress = 0.0;
    bool downloading = false;
    String statusText = 'تحديث جديد متاح: v$newVersion';

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setState) {
            Future<void> startDownload() async {
              setState(() {
                downloading = true;
                progress = 0.0;
                statusText = 'جاري تحميل التحديث...';
              });
              try {
                final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
                final req = await client.getUrl(Uri.parse(apkUrl));
                req.followRedirects = true;
                req.maxRedirects = 6;
                req.headers.set('User-Agent', 'AveoTS10Launcher');
                final res = await req.close();
                final total = res.contentLength;
                final tmpFile = File('${Directory.systemTemp.path}/aveo_update_$newVersion.apk');
                final sink = tmpFile.openWrite();
                int received = 0;

                await for (final chunk in res) {
                  sink.add(chunk);
                  received += chunk.length;
                  if (total > 0 && ctx.mounted) {
                    setState(() {
                      progress = received / total;
                      statusText = 'جاري التحميل... ${(progress * 100).round()}%';
                    });
                  }
                }
                await sink.flush();
                await sink.close();

                if (ctx.mounted) {
                  setState(() {
                    progress = 1.0;
                    statusText = 'تم التحميل! جاري فتح التثبيت...';
                  });
                }
                await _installerChannel.invokeMethod('installApk', {'path': tmpFile.path});
              } catch (e) {
                if (ctx.mounted) {
                  setState(() {
                    downloading = false;
                    statusText = 'فشل التحميل، حاول مرة أخرى.';
                  });
                }
              }
            }

            return AlertDialog(
              backgroundColor: const Color(0xFF0F172A),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              title: const Text(
                'تحديث Aveo Drive متاح',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(statusText, style: const TextStyle(color: Color(0xFF38BDF8), fontWeight: FontWeight.w600)),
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
                    child: const Text('لاحقاً', style: TextStyle(color: Colors.white54)),
                  ),
                if (!downloading)
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF10B981),
                      foregroundColor: Colors.white,
                    ),
                    onPressed: startDownload,
                    child: const Text('تحديث الآن'),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}