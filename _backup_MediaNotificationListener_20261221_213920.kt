package com.aveo.launcher.aveo_ts10_launcher

import android.app.Notification
import android.content.ComponentName
import android.content.Context
import android.media.MediaMetadata
import android.media.session.MediaController
import android.media.session.MediaSessionManager
import android.media.session.PlaybackState
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

class MediaNotificationListener : NotificationListenerService() {

    private var sessionManager: MediaSessionManager? = null
    private var componentName: ComponentName? = null

    private val sessionListener = MediaSessionManager.OnActiveSessionsChangedListener { controllers ->
        updateFromControllers(controllers)
    }

    override fun onListenerConnected() {
        super.onListenerConnected()
        val comp = ComponentName(applicationContext, MediaNotificationListener::class.java)
        componentName = comp
        latestComponent = comp

        val mgr = applicationContext.getSystemService(Context.MEDIA_SESSION_SERVICE) as? MediaSessionManager
        sessionManager = mgr
        if (mgr != null) {
            try {
                mgr.addOnActiveSessionsChangedListener(sessionListener, comp)
                updateFromControllers(mgr.getActiveSessions(comp))
            } catch (_: SecurityException) {
            }
        }
    }

    override fun onListenerDisconnected() {
        try {
            sessionManager?.removeOnActiveSessionsChangedListener(sessionListener)
        } catch (_: Exception) {}
        sessionManager = null
        super.onListenerDisconnected()
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        super.onNotificationPosted(sbn)
        val extras = sbn?.notification?.extras ?: return
        val pkg = sbn.packageName ?: return
        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()?.trim().orEmpty()
        val text = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString()?.trim().orEmpty()

        if (activeController?.packageName == pkg || currentState.isEmpty()) {
            val currentTitle = (currentState["title"] as? String).orEmpty()
            val currentArtist = (currentState["artist"] as? String).orEmpty()
            if (currentTitle.isEmpty() && title.isNotEmpty()) {
                val updated = currentState.toMutableMap()
                updated["app"] = pkg
                updated["title"] = title
                if (currentArtist.isEmpty() && text.isNotEmpty()) {
                    updated["artist"] = text
                }
                currentState = updated
            }
        }
    }

    private fun updateFromControllers(controllers: List<MediaController>?) {
        val list = controllers.orEmpty()
        val active = list.firstOrNull { it.playbackState?.state == PlaybackState.STATE_PLAYING }
            ?: list.firstOrNull()

        activeController = active
        if (active == null) {
            currentState = emptyMap()
            return
        }

        val meta = active.metadata
        val state = active.playbackState
        val pkg = active.packageName ?: ""
        val title = meta?.getString(MediaMetadata.METADATA_KEY_TITLE)
            ?: meta?.getString(MediaMetadata.METADATA_KEY_DISPLAY_TITLE)
            ?: ""
        val artist = meta?.getString(MediaMetadata.METADATA_KEY_ARTIST)
            ?: meta?.getString(MediaMetadata.METADATA_KEY_ALBUM_ARTIST)
            ?: meta?.getString(MediaMetadata.METADATA_KEY_DISPLAY_SUBTITLE)
            ?: ""

        currentState = mapOf(
            "app" to pkg,
            "title" to title,
            "artist" to artist,
            "isPlaying" to (state?.state == PlaybackState.STATE_PLAYING),
            "positionMs" to (state?.position ?: 0L),
            "durationMs" to (meta?.getLong(MediaMetadata.METADATA_KEY_DURATION) ?: 0L)
        )
    }

    companion object {
        @Volatile private var latestComponent: ComponentName? = null
        @Volatile private var activeController: MediaController? = null
        @Volatile private var currentState: Map<String, Any> = emptyMap()

        fun latestState(): Map<String, Any> = currentState

        fun dispatchAction(action: String): Boolean {
            val controls = activeController?.transportControls ?: return false
            return when (action.lowercase()) {
                "play" -> { controls.play(); true }
                "pause" -> { controls.pause(); true }
                "toggle", "playpause" -> {
                    val playing = activeController?.playbackState?.state == PlaybackState.STATE_PLAYING
                    if (playing) controls.pause() else controls.play()
                    true
                }
                "next" -> { controls.skipToNext(); true }
                "prev", "previous" -> { controls.skipToPrevious(); true }
                else -> false
            }
        }
    }
}
