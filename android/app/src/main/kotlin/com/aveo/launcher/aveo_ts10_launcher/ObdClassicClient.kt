package com.aveo.launcher.aveo_ts10_launcher

import android.annotation.SuppressLint
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothManager
import android.bluetooth.BluetoothSocket
import android.content.Context
import android.os.Handler
import android.os.Looper
import java.io.IOException
import java.io.InputStream
import java.io.OutputStream
import java.util.UUID
import java.util.concurrent.atomic.AtomicBoolean

class ObdClassicClient(
    private val context: Context,
    private val onTelemetry: (Map<String, Any>) -> Unit,
    private val onStatus: (String) -> Unit
) {
    private val sppUuid: UUID = UUID.fromString("00001101-0000-1000-8000-00805F9B34FB")
    private val mainHandler = Handler(Looper.getMainLooper())
    private val running = AtomicBoolean(false)

    private var socket: BluetoothSocket? = null
    private var input: InputStream? = null
    private var output: OutputStream? = null
    private var workerThread: Thread? = null

    @SuppressLint("MissingPermission")
    fun start(macAddress: String) {
        if (running.getAndSet(true)) return

        workerThread = Thread {
            try {
                emitStatus("connecting")
                val btManager = context.getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager
                val adapter: BluetoothAdapter = btManager?.adapter
                    ?: throw IOException("Bluetooth adapter not available")

                val device: BluetoothDevice = adapter.getRemoteDevice(macAddress.trim())
                adapter.cancelDiscovery()

                socket = device.createRfcommSocketToServiceRecord(sppUuid)
                socket?.connect()

                input = socket?.inputStream
                output = socket?.outputStream

                initElm327()
                emitStatus("connected")

                while (running.get()) {
                    val rpm = queryPid("010C") { bytes ->
                        if (bytes.size >= 2) ((bytes[0] * 256) + bytes[1]) / 4 else 0
                    }
                    val speed = queryPid("010D") { bytes ->
                        if (bytes.isNotEmpty()) bytes[0] else 0
                    }
                    val coolant = queryPid("0105") { bytes ->
                        if (bytes.isNotEmpty()) bytes[0] - 40 else 0
                    }
                    val voltage = queryVoltage()

                    val payload = mapOf<String, Any>(
                        "connected" to true,
                        "rpm" to (rpm ?: 0),
                        "speed" to (speed ?: 0),
                        "coolant" to (coolant ?: 0),
                        "voltage" to (voltage ?: 0.0)
                    )
                    mainHandler.post { onTelemetry(payload) }
                    Thread.sleep(500)
                }
            } catch (e: Exception) {
                emitStatus("error: ${e.message ?: "unknown"}")
            } finally {
                closeResources()
                running.set(false)
                emitStatus("disconnected")
            }
        }.apply { start() }
    }

    fun stop() {
        running.set(false)
        closeResources()
        workerThread?.interrupt()
        workerThread = null
    }

    private fun initElm327() {
        sendCommand("ATZ")
        Thread.sleep(600)
        sendCommand("ATE0")
        sendCommand("ATL0")
        sendCommand("ATS0")
        sendCommand("ATH0")
        sendCommand("ATSP0")
    }

    private fun queryPid(pid: String, parser: (List<Int>) -> Int): Int? {
        val raw = sendCommand(pid)
        val clean = raw.replace("\\s".toRegex(), "").uppercase()
        val expectedHeader = "41" + pid.substring(2)
        val idx = clean.indexOf(expectedHeader)
        if (idx == -1) return null

        val dataHex = clean.substring(idx + expectedHeader.length)
        val bytes = mutableListOf<Int>()
        var i = 0
        while (i + 1 < dataHex.length && bytes.size < 4) {
            val b = dataHex.substring(i, i + 2).toIntOrNull(16) ?: break
            bytes.add(b)
            i += 2
        }
        return if (bytes.isNotEmpty()) parser(bytes) else null
    }

    private fun queryVoltage(): Double? {
        val raw = sendCommand("ATRV")
        val match = Regex("([0-9]+\\.?[0-9]*)").find(raw)
        return match?.groupValues?.get(1)?.toDoubleOrNull()
    }

    private fun sendCommand(cmd: String): String {
        val out = output ?: return ""
        val inp = input ?: return ""

        out.write("$cmd\r".toByteArray(Charsets.US_ASCII))
        out.flush()

        val sb = StringBuilder()
        val buffer = ByteArray(128)
        val deadline = System.currentTimeMillis() + 1500
        while (System.currentTimeMillis() < deadline && running.get()) {
            if (inp.available() > 0) {
                val count = inp.read(buffer)
                if (count > 0) {
                    val chunk = String(buffer, 0, count, Charsets.US_ASCII)
                    sb.append(chunk)
                    if (chunk.contains('>')) break
                }
            } else {
                Thread.sleep(20)
            }
        }
        return sb.toString().replace(">", "").trim()
    }

    private fun emitStatus(status: String) {
        mainHandler.post { onStatus(status) }
    }

    private fun closeResources() {
        try { input?.close() } catch (_: Exception) {}
        try { output?.close() } catch (_: Exception) {}
        try { socket?.close() } catch (_: Exception) {}
        input = null
        output = null
        socket = null
    }
}