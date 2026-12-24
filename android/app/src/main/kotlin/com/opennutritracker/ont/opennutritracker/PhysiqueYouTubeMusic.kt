// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.
package com.opennutritracker.ont.opennutritracker

import android.content.ActivityNotFoundException
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.media.MediaMetadata
import android.media.session.MediaController
import android.media.session.MediaSessionManager
import android.media.session.PlaybackState
import android.net.Uri
import android.provider.Settings
import android.service.notification.NotificationListenerService
import androidx.fragment.app.FragmentActivity
import androidx.lifecycle.DefaultLifecycleObserver
import androidx.lifecycle.LifecycleOwner
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Android shows the phone's players only to an app whose notification listener
 * the user turned on. This one reads nothing: the manifest asks Android to send
 * it no notification at all.
 */
class PhysiqueMediaAccess : NotificationListenerService()

/**
 * Shows what the YouTube Music app plays and passes play, pause and skip on to
 * it, for `ChannelYouTubeMusic` in Dart. The songs play in that app; no other
 * app's player is looked at.
 */
class PhysiqueYouTubeMusic(
    private val activity: FragmentActivity,
    messenger: BinaryMessenger,
) : DefaultLifecycleObserver {

    private val app: Context = activity.applicationContext
    private val channel = MethodChannel(messenger, "physiqueos/youtube-music")
    private val sessions = app.getSystemService(MediaSessionManager::class.java)
    private val access = ComponentName(app, PhysiqueMediaAccess::class.java)
    private var player: MediaController? = null
    private var isWatching = false

    private val onSessions =
        MediaSessionManager.OnActiveSessionsChangedListener {
            follow(it.orEmpty())
            send()
        }

    private val onPlayer = object : MediaController.Callback() {
        override fun onPlaybackStateChanged(state: PlaybackState?) = send()
        override fun onMetadataChanged(metadata: MediaMetadata?) = send()
        override fun onSessionDestroyed() {
            follow(emptyList())
            send()
        }
    }

    init {
        activity.lifecycle.addObserver(this)
        channel.setMethodCallHandler { call, result ->
            try {
                val controls = player?.transportControls
                when (call.method) {
                    "state" -> return@setMethodCallHandler result.success(state())
                    "play" -> controls?.play()
                    "pause" -> controls?.pause()
                    "next" -> controls?.skipToNext()
                    "previous" -> controls?.skipToPrevious()
                    "open" -> app.packageManager.getLaunchIntentForPackage(PACKAGE)
                        ?.let(activity::startActivity)
                    "install" -> install()
                    "settings" -> activity.startActivity(
                        Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS),
                    )
                    else -> return@setMethodCallHandler result.notImplemented()
                }
                result.success(null)
            } catch (e: Exception) {
                result.error("youtube-music", e.message, null)
            }
        }
    }

    /** The user may come back from allowing it, or from choosing a song. */
    override fun onResume(owner: LifecycleOwner) = send()

    override fun onDestroy(owner: LifecycleOwner) {
        channel.setMethodCallHandler(null)
        if (isWatching) sessions.removeOnActiveSessionsChangedListener(onSessions)
        follow(emptyList())
    }

    private fun send() = channel.invokeMethod("state", state())

    /** Its page in the phone's store, or on the web on a phone without one. */
    private fun install() {
        val page = "details?id=$PACKAGE"
        try {
            activity.startActivity(
                Intent(Intent.ACTION_VIEW, Uri.parse("market://$page")),
            )
        } catch (e: ActivityNotFoundException) {
            activity.startActivity(
                Intent(
                    Intent.ACTION_VIEW,
                    Uri.parse("https://play.google.com/store/apps/$page"),
                ),
            )
        }
    }

    private fun state(): Map<String, Any?> {
        // Also null for one that is turned off in the phone's Settings.
        if (app.packageManager.getLaunchIntentForPackage(PACKAGE) == null) {
            return mapOf("installed" to false)
        }
        try {
            if (!isWatching) {
                sessions.addOnActiveSessionsChangedListener(onSessions, access)
                isWatching = true
            }
            follow(sessions.getActiveSessions(access))
        } catch (e: SecurityException) {
            // Not allowed, or taken back.
            follow(emptyList())
            isWatching = false
            return mapOf("access" to false)
        }
        val song = player?.metadata
        return mapOf(
            "access" to true,
            "title" to song?.getString(MediaMetadata.METADATA_KEY_TITLE),
            "artist" to song?.getString(MediaMetadata.METADATA_KEY_ARTIST),
            "isPlaying" to
                (player?.playbackState?.state == PlaybackState.STATE_PLAYING),
        )
    }

    private fun follow(all: List<MediaController>) {
        val found = all.firstOrNull { it.packageName == PACKAGE }
        if (found?.sessionToken == player?.sessionToken) return
        player?.unregisterCallback(onPlayer)
        player = found
        found?.registerCallback(onPlayer)
    }

    private companion object {
        const val PACKAGE = "com.google.android.apps.youtube.music"
    }
}
