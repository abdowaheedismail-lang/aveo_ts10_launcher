package com.aveo.launcher.aveo_ts10_launcher

import android.content.Intent
import android.net.Uri
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var obdClient: ObdClassicClient? = null
    private var obdEventSink: EventChannel.EventSink? = null
    private var headlightsEventSink: EventChannel.EventSink? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        EventChannel(messenger, "aveo_ts10/headlights").setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    headlightsEventSink = events
                    events?.success(false)
                }

                override fun onCancel(arguments: Any?) {
                    headlightsEventSink = null
                }
            }
        )

        EventChannel(messenger, "aveo_ts10/obd").setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    obdEventSink = events
                }

                override fun onCancel(arguments: Any?) {
                    obdEventSink = null
                }
            }
        )

        MethodChannel(messenger, "aveo_ts10/obd_control").setMethodCallHandler { call, result ->
            when (call.method) {
                "startObd" -> {
                    val mac = call.argument<String>("mac")
                    if (mac.isNullOrBlank()) {
                        result.error("INVALID_ARGS", "MAC address is required", null)
                        return@setMethodCallHandler
                    }
                    obdClient?.stop()
                    obdClient = ObdClassicClient(
                        context = applicationContext,
                        onTelemetry = { data ->
                            runOnUiThread { obdEventSink?.success(data) }
                        },
                        onStatus = { status ->
                            runOnUiThread {
                                obdEventSink?.success(mapOf("status" to status))
                            }
                        }
                    ).also { it.start(mac) }
                    result.success(true)
                }
                "stopObd" -> {
                    obdClient?.stop()
                    obdClient = null
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(messenger, "com.aveo.launcher/media_control")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getMediaState" -> result.success(MediaNotificationListener.latestState())
                    "playPause" -> result.success(MediaNotificationListener.dispatchAction("toggle"))
                    "next" -> result.success(MediaNotificationListener.dispatchAction("next"))
                    "previous" -> result.success(MediaNotificationListener.dispatchAction("previous"))
                    "command" -> {
                        val action = call.argument<String>("action") ?: ""
                        result.success(MediaNotificationListener.dispatchAction(action))
                    }
                    "openNotificationAccess", "openNotificationListenerSettings" -> {
                        try {
                            val intent = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS).apply {
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("SETTINGS_ERROR", e.message, null)
                        }
                    }
                    "openAppInfo" -> {
                        try {
                            val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                                data = Uri.parse("package:$packageName")
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("APP_INFO_ERROR", e.message, null)
                        }
                    }
                    "openUrl" -> {
                        val url = call.argument<String>("url")
                        if (url.isNullOrBlank()) {
                            result.error("INVALID_URL", "URL is required", null)
                        } else {
                            try {
                                val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url)).apply {
                                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                }
                                startActivity(intent)
                                result.success(true)
                            } catch (e: Exception) {
                                result.error("URL_ERROR", e.message, null)
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onDestroy() {
        if (isFinishing) {
            obdClient?.stop()
            obdClient = null
        }
        headlightsEventSink = null
        obdEventSink = null
        super.onDestroy()
    }
}
