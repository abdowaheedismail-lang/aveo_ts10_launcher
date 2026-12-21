package com.aveo.launcher.aveo_ts10_launcher

import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothDevice
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.database.ContentObserver
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val TAG = "AveoLauncherMain"
        private const val MEDIA_CONTROL_CHANNEL = "com.aveo.launcher/media_control"
        private const val OBD_EVENT_CHANNEL = "aveo_ts10/obd"
        private const val HEADLIGHTS_EVENT_CHANNEL = "aveo_ts10/headlights"
    }

    private var obdClient: ObdClassicClient? = null
    private var headlightsReceiver: BroadcastReceiver? = null
    private var brightnessObserver: ContentObserver? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, MEDIA_CONTROL_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getMediaState" -> result.success(MediaNotificationListener.latestState())
                    "playPause", "next", "previous" -> result.success(MediaNotificationListener.sendAction(call.method))
                    else -> result.notImplemented()
                }
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, OBD_EVENT_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    if (events == null) return
                    startAutoObd(events)
                }

                override fun onCancel(arguments: Any?) {
                    stopObd()
                }
            })

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, HEADLIGHTS_EVENT_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    if (events == null) return
                    registerHeadlightListeners(events)
                }

                override fun onCancel(arguments: Any?) {
                    unregisterHeadlightListeners()
                }
            })
    }

    private fun startAutoObd(events: EventChannel.EventSink) {
        stopObd()
        val mainHandler = Handler(Looper.getMainLooper())
        val adapter = BluetoothAdapter.getDefaultAdapter()

        if (adapter == null || !adapter.isEnabled) {
            events.success(mapOf("status" to "disconnected", "message" to "Bluetooth disabled"))
            return
        }

        val targetDevice: BluetoothDevice? = try {
            adapter.bondedDevices.firstOrNull { device ->
                val name = device.name?.uppercase() ?: ""
                name.contains("OBD") || name.contains("ELM")
            }
        } catch (e: SecurityException) {
            Log.e(TAG, "Missing Bluetooth permission", e)
            events.success(mapOf("status" to "error", "message" to "Missing Bluetooth permission"))
            return
        }

        if (targetDevice == null) {
            events.success(mapOf("status" to "disconnected", "message" to "OBDII device not paired"))
            return
        }

        obdClient = ObdClassicClient(
            context = this@MainActivity,
            onTelemetry = { data ->
                mainHandler.post { events.success(data) }
            },
            onStatus = { status ->
                mainHandler.post { events.success(mapOf("status" to status)) }
            }
        )
        obdClient?.start(targetDevice.address)
    }

    private fun stopObd() {
        obdClient?.stop()
        obdClient = null
    }

    private fun registerHeadlightListeners(events: EventChannel.EventSink) {
        unregisterHeadlightListeners()
        val mainHandler = Handler(Looper.getMainLooper())

        val initialBright = try {
            Settings.System.getInt(contentResolver, Settings.System.SCREEN_BRIGHTNESS)
        } catch (e: Exception) {
            128
        }
        events.success(initialBright < 90)

        headlightsReceiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                val action = intent?.action ?: return
                val isOn = when {
                    intent.hasExtra("ill") -> intent.getBooleanExtra("ill", false)
                    intent.hasExtra("status") -> intent.getIntExtra("status", 0) == 1
                    intent.hasExtra("state") -> intent.getIntExtra("state", 0) == 1
                    else -> action.contains("ON", ignoreCase = true)
                }
                mainHandler.post { events.success(isOn) }
            }
        }

        val filter = IntentFilter().apply {
            addAction("com.syu.ms.ill")
            addAction("com.ts.main.ill")
            addAction("android.intent.action.ILL_STATUS")
            addAction("com.aveo.launcher.HEADLIGHTS")
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(headlightsReceiver, filter, Context.RECEIVER_EXPORTED)
        } else {
            registerReceiver(headlightsReceiver, filter)
        }

        val brightnessUri: Uri = Settings.System.getUriFor(Settings.System.SCREEN_BRIGHTNESS)
        brightnessObserver = object : ContentObserver(mainHandler) {
            override fun onChange(selfChange: Boolean) {
                super.onChange(selfChange)
                try {
                    val bright = Settings.System.getInt(contentResolver, Settings.System.SCREEN_BRIGHTNESS)
                    events.success(bright < 90)
                } catch (_: Exception) {
                }
            }
        }
        contentResolver.registerContentObserver(brightnessUri, false, brightnessObserver!!)
    }

    private fun unregisterHeadlightListeners() {
        headlightsReceiver?.let { try { unregisterReceiver(it) } catch (_: Exception) {} }
        headlightsReceiver = null
        brightnessObserver?.let { try { contentResolver.unregisterContentObserver(it) } catch (_: Exception) {} }
        brightnessObserver = null
    }

    override fun onDestroy() {
        stopObd()
        unregisterHeadlightListeners()
        super.onDestroy()
    }
}
