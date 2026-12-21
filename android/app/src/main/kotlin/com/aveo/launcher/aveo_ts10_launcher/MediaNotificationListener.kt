package com.aveo.launcher.aveo_ts10_launcher

import android.content.ComponentName
import android.content.Context
import android.media.AudioManager
import android.media.MediaMetadata
import android.media.session.MediaController
import android.media.session.MediaSessionManager
import android.media.session.PlaybackState
import android.service.notification.NotificationListenerService

class MediaNotificationListener : NotificationListenerService() {

    companion object {
        @Volatile
        private var instance: MediaNotificationListener? = null
        @Volatile
        private var activeController: MediaController? = null

        fun latestState(): Map<String, Any> {
            val ctx = instance?.applicationContext
            val controller = instance?.resolveActiveController() ?: activeController

            if (controller != null) {
                val metadata = controller.metadata
                val playback = controller.playbackState
                val isPlaying = playback?.state == PlaybackState.STATE_PLAYING ||
                    (ctx != null && isAudioActive(ctx))
                val title = metadata?.getString(MediaMetadata.METADATA_KEY_TITLE)
                    ?: metadata?.getString(MediaMetadata.METADATA_KEY_DISPLAY_TITLE)
                    ?: ""
                val artist = metadata?.getString(MediaMetadata.METADATA_KEY_ARTIST)
                    ?: metadata?.getString(MediaMetadata.METADATA_KEY_ALBUM_ARTIST)
                    ?: ""
                val duration = metadata?.getLong(MediaMetadata.METADATA_KEY_DURATION) ?: 0L
                val position = playback?.position ?: 0L

                return mapOf(
                    "title" to title,
                    "artist" to artist,
                    "isPlaying" to isPlaying,
                    "duration" to duration,
                    "position" to position,
                    "packageName" to (controller.packageName ?: "")
                )
            }

            val fallbackPlaying = ctx != null && isAudioActive(ctx)
            return mapOf(
                "title" to "",
                "artist" to "",
                "isPlaying" to fallbackPlaying,
                "duration" to 0L,
                "position" to 0L,
                "packageName" to ""
            )
        }

        fun sendAction(action: String): Boolean {
            val controller = instance?.resolveActiveController() ?: activeController ?: return false
            val controls = controller.transportControls
            return when (action) {
                "playPause" -> {
                    val state = controller.playbackState?.state
                    if (state == PlaybackState.STATE_PLAYING) {
                        controls.pause()
                    } else {
                        controls.play()
                    }
                    true
                }
                "next" -> {
                    controls.skipToNext()
                    true
                }
                "previous" -> {
                    controls.skipToPrevious()
                    true
                }
                else -> false
            }
        }

        private fun isAudioActive(context: Context): Boolean {
            return try {
                val am = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
                am.isMusicActive
            } catch (_: Exception) {
                false
            }
        }
    }

    override fun onListenerConnected() {
        super.onListenerConnected()
        instance = this
        resolveActiveController()
    }

    override fun onListenerDisconnected() {
        super.onListenerDisconnected()
        if (instance === this) instance = null
        activeController = null
    }

    private fun resolveActiveController(): MediaController? {
        return try {
            val msm = getSystemService(Context.MEDIA_SESSION_SERVICE) as MediaSessionManager
            val cn = ComponentName(this, MediaNotificationListener::class.java)
            val controllers = msm.getActiveSessions(cn)
            val playing = controllers.firstOrNull {
                it.playbackState?.state == PlaybackState.STATE_PLAYING
            }
            val chosen = playing ?: controllers.firstOrNull()
            activeController = chosen
            chosen
        } catch (_: Exception) {
            activeController
        }
    }
}
