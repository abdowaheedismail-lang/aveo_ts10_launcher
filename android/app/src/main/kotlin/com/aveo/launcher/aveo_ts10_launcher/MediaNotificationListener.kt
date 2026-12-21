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
        var currentTitle: String = "Ready to Play"
        var currentArtist: String = "Tap Play or Open Media App"
        var currentApp: String = "Media"
        var isPlaying: Boolean = false
        var positionMs: Long = 0L
        var durationMs: Long = 0L

        fun refreshActiveSession(context: Context) {
            val audioManager = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
            var sessionFound = false
            try {
                val manager = context.getSystemService(Context.MEDIA_SESSION_SERVICE) as MediaSessionManager
                val component = ComponentName(context, MediaNotificationListener::class.java)
                val controllers: List<MediaController> = manager.getActiveSessions(component)
                if (controllers.isNotEmpty()) {
                    sessionFound = true
                    val active = controllers.firstOrNull {
                        it.playbackState?.state == PlaybackState.STATE_PLAYING
                    } ?: controllers.first()

                    val meta = active.metadata
                    val state = active.playbackState
                    val pkg = active.packageName.lowercase()

                    currentApp = when {
                        pkg.contains("anghami") -> "Anghami"
                        pkg.contains("spotify") -> "Spotify"
                        pkg.contains("youtube") -> "YouTube"
                        pkg.contains("soundcloud") -> "SoundCloud"
                        pkg.contains("radio") -> "FM Radio"
                        pkg.contains("bt") -> "Bluetooth Audio"
                        else -> "Media"
                    }
                    currentTitle = meta?.getString(MediaMetadata.METADATA_KEY_TITLE)
                        ?: meta?.getString(MediaMetadata.METADATA_KEY_DISPLAY_TITLE)
                        ?: currentApp
                    currentArtist = meta?.getString(MediaMetadata.METADATA_KEY_ARTIST)
                        ?: meta?.getString(MediaMetadata.METADATA_KEY_ALBUM_ARTIST)
                        ?: "Synced with Head-Unit"
                    durationMs = meta?.getLong(MediaMetadata.METADATA_KEY_DURATION) ?: 0L
                    positionMs = state?.position ?: 0L
                    isPlaying = state?.state == PlaybackState.STATE_PLAYING
                }
            } catch (_: Exception) {
            }

            if (!sessionFound) {
                isPlaying = audioManager.isMusicActive
                if (isPlaying && currentTitle == "Ready to Play") {
                    currentApp = "Head-Unit Audio"
                    currentTitle = "Playing Audio"
                    currentArtist = "Enable Media Sync for Track Info"
                }
            }
        }
    }
}
