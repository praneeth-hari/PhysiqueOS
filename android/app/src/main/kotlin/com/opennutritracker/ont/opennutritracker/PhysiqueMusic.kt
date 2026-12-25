// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.
package com.opennutritracker.ont.opennutritracker

import android.content.ComponentName
import android.content.ContentUris
import android.content.Context
import android.net.Uri
import android.provider.MediaStore
import androidx.annotation.OptIn
import androidx.core.content.ContextCompat
import androidx.fragment.app.FragmentActivity
import androidx.lifecycle.DefaultLifecycleObserver
import androidx.lifecycle.LifecycleOwner
import androidx.media3.common.MediaItem
import androidx.media3.common.MediaMetadata
import androidx.media3.common.Player
import androidx.media3.common.util.UnstableApi
import androidx.media3.common.util.Util
import androidx.media3.session.MediaController
import androidx.media3.session.SessionToken
import com.google.common.util.concurrent.ListenableFuture
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlin.concurrent.thread

/**
 * Lists the phone's songs for `ChannelPhoneMusic` in Dart, and passes on what
 * the user does to [PhysiqueMusicService]. Every change comes back as `state`.
 */
class PhysiqueMusic(activity: FragmentActivity, messenger: BinaryMessenger) :
    DefaultLifecycleObserver, Player.Listener, MediaController.Listener {

    private val app: Context = activity.applicationContext
    private val main = ContextCompat.getMainExecutor(app)
    private val channel = MethodChannel(messenger, "physiqueos/music")
    private var controller: ListenableFuture<MediaController>? = null

    init {
        activity.lifecycle.addObserver(this)
        channel.setMethodCallHandler { call, result ->
            if (call.method == "songs") {
                answerSongs(result)
            } else if (call.method == "state" && !PhysiqueMusicService.isRunning) {
                result.success(null)
            } else {
                withPlayer(result) { handle(call, it) }
            }
        }
    }

    /** The service goes on without us, for as long as it plays. */
    override fun onDestroy(owner: LifecycleOwner) {
        channel.setMethodCallHandler(null)
        controller?.let(MediaController::releaseFuture)
        controller = null
    }

    override fun onDisconnected(controller: MediaController) {
        this.controller = null
        channel.invokeMethod("state", null)
    }

    override fun onEvents(player: Player, events: Player.Events) {
        channel.invokeMethod("state", stateOf(player))
    }

    private fun withPlayer(
        result: MethodChannel.Result,
        action: (MediaController) -> Any?,
    ) {
        val future = controller ?: MediaController.Builder(
            app,
            SessionToken(app, ComponentName(app, PhysiqueMusicService::class.java)),
        ).setListener(this).buildAsync().also { future ->
            controller = future
            future.addListener(
                { runCatching { future.get().addListener(this) } },
                main,
            )
        }
        future.addListener(
            {
                try {
                    result.success(action(future.get()))
                } catch (e: Exception) {
                    if (controller === future && !future.isConnected()) controller = null
                    result.error("music", e.message, null)
                }
            },
            main,
        )
    }

    private fun ListenableFuture<MediaController>.isConnected() =
        runCatching { get().isConnected }.getOrDefault(false)

    @OptIn(UnstableApi::class)
    private fun handle(call: MethodCall, player: MediaController): Any? {
        when (call.method) {
            "state" -> return stateOf(player)
            "play" -> {
                val songs = call.argument<List<Map<String, Any?>>>("songs").orEmpty()
                player.setMediaItems(songs.map(::itemOf), call.argument<Int>("index") ?: 0, 0)
                player.prepare()
                player.play()
            }
            "toggle" -> Util.handlePlayPauseButtonAction(player)
            "next" -> player.seekToNext()
            "previous" -> player.seekToPrevious()
            "seek" -> player.seekTo((call.arguments as Number).toLong())
            "shuffle" -> player.shuffleModeEnabled = call.arguments as Boolean
            "repeat" -> player.repeatMode = when (call.arguments) {
                "one" -> Player.REPEAT_MODE_ONE
                "all" -> Player.REPEAT_MODE_ALL
                else -> Player.REPEAT_MODE_OFF
            }
            "getVolume" -> return player.volume.toDouble()
            "setVolume" -> player.volume = (call.arguments as Number).toFloat().coerceIn(0f, 1f)
            else -> throw IllegalArgumentException(call.method)
        }
        return null
    }

    private fun itemOf(song: Map<String, Any?>) = MediaItem.Builder()
        .setMediaId(song["id"].toString())
        .setMediaMetadata(
            MediaMetadata.Builder()
                .setTitle(song["title"] as String?)
                .setArtist(song["artist"] as String?)
                .setArtworkUri(
                    (song["album"] as Number?)?.let {
                        ContentUris.withAppendedId(ALBUM_COVERS, it.toLong())
                    },
                )
                .build(),
        )
        .build()

    @OptIn(UnstableApi::class)
    private fun stateOf(player: Player): Map<String, Any?>? {
        val song = player.currentMediaItem ?: return null
        return mapOf(
            "id" to song.mediaId.toLongOrNull(),
            "index" to player.currentMediaItemIndex,
            "count" to player.mediaItemCount,
            "isPlaying" to !Util.shouldShowPlayButton(player),
            "position" to player.currentPosition,
            "shuffle" to player.shuffleModeEnabled,
            "repeat" to when (player.repeatMode) {
                Player.REPEAT_MODE_ONE -> "one"
                Player.REPEAT_MODE_ALL -> "all"
                else -> "off"
            },
            "failed" to (player.playerError != null),
        )
    }

    private fun answerSongs(result: MethodChannel.Result) {
        thread {
            val songs = runCatching(::readSongs)
            main.execute {
                songs.fold(result::success) { result.error("music", it.message, null) }
            }
        }
    }

    private fun readSongs(): List<Map<String, Any?>> {
        val columns = arrayOf(
            MediaStore.Audio.Media._ID,
            MediaStore.Audio.Media.TITLE,
            MediaStore.Audio.Media.ARTIST,
            MediaStore.Audio.Media.DURATION,
            MediaStore.Audio.Media.ALBUM_ID,
        )
        val cursor = app.contentResolver.query(
            MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
            columns,
            "${MediaStore.Audio.Media.IS_MUSIC} != 0",
            null,
            "${MediaStore.Audio.Media.TITLE} COLLATE NOCASE",
        ) ?: return emptyList()
        return cursor.use {
            buildList {
                while (it.moveToNext()) {
                    add(
                        mapOf(
                            "id" to it.getLong(0),
                            "title" to it.getString(1),
                            // What Android says when the file names nobody.
                            "artist" to it.getString(2)
                                ?.takeIf { name -> name != MediaStore.UNKNOWN_STRING },
                            "duration" to it.getLong(3),
                            "album" to it.getLong(4),
                        ),
                    )
                }
            }
        }
    }

    private companion object {
        val ALBUM_COVERS: Uri = Uri.parse("content://media/external/audio/albumart")
    }
}
