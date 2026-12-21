package com.aveo.launcher.aveo_ts10_launcher

import android.app.UiModeManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.res.Configuration
import android.database.ContentObserver
import android.media.AudioManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.provider.Settings
import android.view.KeyEvent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val illChannelName = "aveo_ts10/headlights"
    private val mediaChannelName = "com.aveo.launcher/media_control"
    private var eventSink: EventChannel.EventSink? = null
    private var illReceiver: BroadcastReceiver? = null
    private var brightnessObserver: ContentObserver? = null
    private var lastBrightness: Int = -1

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, illChannelName)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    eventSink = events
                    registerIllListeners()
                    events?.success(false)
                }

                override fun onCancel(arguments: Any?) {
                    unregisterIllListeners()
                    eventSink = null
                }
            })

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, mediaChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "openNotificationAccess", "openNotificationListenerSettings" -> {
                        try {
                            val intent = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
                            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("ERR", e.message, null)
                        }
                    }
                    "openAppInfo" -> {
                        try {
                            val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                            intent.data = Uri.parse("package:$packageName")
                            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("ERR", e.message, null)
                        }
                    }
                    "playPause", "mediaPlayPause" -> {
                        dispatchMediaKey(KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE)
                        result.success(true)
                    }
                    "next", "mediaNext" -> {
                        dispatchMediaKey(KeyEvent.KEYCODE_MEDIA_NEXT)
                        result.success(true)
                    }
                    "previous", "mediaPrevious" -> {
                        dispatchMediaKey(KeyEvent.KEYCODE_MEDIA_PREVIOUS)
                        result.success(true)
                    }
                    "getMediaState" -> {
                        try {
                            MediaNotificationListener.refreshActiveSession(this)
                            val data = hashMapOf<String, Any>(
                                "title" to MediaNotificationListener.currentTitle,
                                "artist" to MediaNotificationListener.currentArtist,
                                "app" to MediaNotificationListener.currentApp,
                                "isPlaying" to MediaNotificationListener.isPlaying,
                                "positionMs" to MediaNotificationListener.positionMs,
                                "durationMs" to MediaNotificationListener.durationMs
                            )
                            result.success(data)
                        } catch (e: Exception) {
                            result.success(null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun registerIllListeners() {
        val filter = IntentFilter().apply {
            addAction("com.tw.car.ill")
            addAction("com.ts.mainui.ill")
            addAction("com.ts.canbus.ill")
            addAction("com.syu.ms.ill")
            addAction("com.qf.car.ill")
            addAction("com.ts.mainui.action.ILL_STATE")
            addAction("com.autochips.bluetooth.ILL")
            addAction("android.intent.action.HEADLIGHT_CHANGED")
            addAction("com.car.ill")
            addAction("com.microntek.ill")
            addAction(UiModeManager.ACTION_ENTER_CAR_MODE)
            addAction(Intent.ACTION_CONFIGURATION_CHANGED)
        }

        illReceiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                if (intent == null) return
                if (intent.action == Intent.ACTION_CONFIGURATION_CHANGED) {
                    val isNight = (resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK) == Configuration.UI_MODE_NIGHT_YES
                    eventSink?.success(isNight)
                    return
                }
                val extras = intent.extras
                var state = false
                if (extras != null) {
                    for (key in extras.keySet()) {
                        val v = extras.get(key)
                        if (v is Boolean && v) state = true
                        if (v is Int && v == 1) state = true
                        if (v is String && (v == "1" || v.equals("true", true) || v.equals("on", true))) state = true
                    }
                }
                eventSink?.success(state)
            }
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(illReceiver, filter, Context.RECEIVER_EXPORTED)
        } else {
            registerReceiver(illReceiver, filter)
        }

        try {
            lastBrightness = Settings.System.getInt(contentResolver, Settings.System.SCREEN_BRIGHTNESS)
        } catch (_: Exception) {}

        brightnessObserver = object : ContentObserver(Handler(Looper.getMainLooper())) {
            override fun onChange(selfChange: Boolean) {
                try {
                    val b = Settings.System.getInt(contentResolver, Settings.System.SCREEN_BRIGHTNESS)
                    if (lastBrightness > 0) {
                        if (b < lastBrightness - 10 || b <= 90) {
                            eventSink?.success(true)
                        } else if (b > lastBrightness + 10 || b >= 140) {
                            eventSink?.success(false)
                        }
                    }
                    lastBrightness = b
                } catch (_: Exception) {}
            }
        }
        contentResolver.registerContentObserver(
            Settings.System.getUriFor(Settings.System.SCREEN_BRIGHTNESS),
            false,
            brightnessObserver!!
        )
    }

    private fun unregisterIllListeners() {
        illReceiver?.let {
            try { unregisterReceiver(it) } catch (_: Exception) {}
        }
        illReceiver = null
        brightnessObserver?.let {
            try { contentResolver.unregisterContentObserver(it) } catch (_: Exception) {}
        }
        brightnessObserver = null
    }

    private fun dispatchMediaKey(keyCode: Int) {
        try {
            val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
            val now = SystemClock.uptimeMillis()
            val down = KeyEvent(now, now, KeyEvent.ACTION_DOWN, keyCode, 0)
            val up = KeyEvent(now, now, KeyEvent.ACTION_UP, keyCode, 0)
            am.dispatchMediaKeyEvent(down)
            am.dispatchMediaKeyEvent(up)
        } catch (_: Exception) {}
    }
}

