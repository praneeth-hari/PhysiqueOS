package com.opennutritracker.ont.opennutritracker

import android.app.PendingIntent
import android.content.Intent
import android.net.Uri
import androidx.annotation.OptIn
import androidx.media3.common.AudioAttributes
import androidx.media3.common.C
import androidx.media3.common.ForwardingPlayer
import androidx.media3.common.MediaItem
import androidx.media3.common.MediaMetadata
import androidx.media3.common.PlaybackException
import androidx.media3.common.Player
import androidx.media3.common.util.UnstableApi
import androidx.media3.datasource.DefaultHttpDataSource
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.exoplayer.source.DefaultMediaSourceFactory
import androidx.media3.session.MediaSession
import androidx.media3.session.MediaSessionService
import app.aeri.mobile.RustCore
import app.aeri.mobile.Track
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import java.io.IOException
import java.util.concurrent.CopyOnWriteArraySet

/**
 * Process-scoped Media3 service that owns ExoPlayer, [AeriQueueEngine],
 * stream URL resolution, and unified error recovery independently of [MainActivity].
 */
@OptIn(UnstableApi::class)
class AeriPlaybackService : MediaSessionService() {

    interface StateListener {
        fun onMetadataChanged()
        fun onQueueChanged()
        fun onPlaybackChanged()
        fun onPositionChanged(positionMs: Long, durationMs: Long)
        fun onError(message: String)
    }

    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main)
    private val engine = AeriQueueEngine()
    private lateinit var exoPlayer: ExoPlayer
    private var mediaSession: MediaSession? = null

    private var playJob: Job? = null
    private var radioJob: Job? = null
    private var positionJob: Job? = null

    private var isBuffering: Boolean = false
    private var lastKnownPositionMs: Long = 0L

    override fun onCreate() {
        super.onCreate()
        instance = this

        val httpDataSourceFactory = DefaultHttpDataSource.Factory()
            .setUserAgent(
                "Mozilla/5.0 (Macintosh; Intel Mac OS X 15_7_3) " +
                    "AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Safari/605.1.15",
            )
            .setAllowCrossProtocolRedirects(true)

        exoPlayer = ExoPlayer.Builder(this)
            .setMediaSourceFactory(DefaultMediaSourceFactory(httpDataSourceFactory))
            .setAudioAttributes(
                AudioAttributes.Builder()
                    .setContentType(C.AUDIO_CONTENT_TYPE_MUSIC)
                    .setUsage(C.USAGE_MEDIA)
                    .build(),
                true,
            )
            .setHandleAudioBecomingNoisy(true)
            .setWakeMode(C.WAKE_MODE_LOCAL)
            .build()

        exoPlayer.addListener(playerListener)

        val sessionPlayer = object : ForwardingPlayer(exoPlayer) {
            override fun getAvailableCommands(): Player.Commands =
                super.getAvailableCommands().buildUpon()
                    .add(Player.COMMAND_SEEK_TO_NEXT)
                    .add(Player.COMMAND_SEEK_TO_NEXT_MEDIA_ITEM)
                    .add(Player.COMMAND_SEEK_TO_PREVIOUS)
                    .add(Player.COMMAND_SEEK_TO_PREVIOUS_MEDIA_ITEM)
                    .add(Player.COMMAND_SET_SHUFFLE_MODE)
                    .add(Player.COMMAND_SET_REPEAT_MODE)
                    .build()

            override fun isCommandAvailable(command: Int): Boolean = when (command) {
                Player.COMMAND_SEEK_TO_NEXT,
                Player.COMMAND_SEEK_TO_NEXT_MEDIA_ITEM,
                Player.COMMAND_SEEK_TO_PREVIOUS,
                Player.COMMAND_SEEK_TO_PREVIOUS_MEDIA_ITEM,
                Player.COMMAND_SET_SHUFFLE_MODE,
                Player.COMMAND_SET_REPEAT_MODE -> true
                else -> super.isCommandAvailable(command)
            }

            override fun getMediaMetadata(): MediaMetadata =
                engine.currentEntry()?.let { buildMetadata(it.track) }
                    ?: super.getMediaMetadata()

            override fun hasNextMediaItem(): Boolean = engine.hasNext()
            override fun hasPreviousMediaItem(): Boolean = engine.queue.isNotEmpty()
            override fun seekToNext() = skipNext(fromUser = true)
            override fun seekToNextMediaItem() = skipNext(fromUser = true)
            override fun seekToPrevious() = skipPrevious()
            override fun seekToPreviousMediaItem() = skipPrevious()
            override fun getShuffleModeEnabled(): Boolean = engine.shuffleEnabled
            override fun setShuffleModeEnabled(shuffleModeEnabled: Boolean) {
                this@AeriPlaybackService.setShuffle(shuffleModeEnabled)
            }
            override fun getRepeatMode(): Int = toPlayerRepeat(engine.repeatMode)
            override fun setRepeatMode(repeatMode: Int) {
                this@AeriPlaybackService.setRepeat(fromPlayerRepeat(repeatMode))
            }
        }

        val launch = packageManager.getLaunchIntentForPackage(packageName)
            ?: Intent(this, MainActivity::class.java)
        val sessionActivityPendingIntent = PendingIntent.getActivity(
            this,
            0,
            launch,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )

        mediaSession = MediaSession.Builder(this, sessionPlayer)
            .setSessionActivity(sessionActivityPendingIntent)
            .build()
    }

    override fun onGetSession(controllerInfo: MediaSession.ControllerInfo): MediaSession? =
        mediaSession

    override fun onTaskRemoved(rootIntent: Intent?) {
        if (!exoPlayer.playWhenReady && !exoPlayer.isPlaying) {
            stopSelf()
        }
    }

    override fun onDestroy() {
        if (instance === this) instance = null
        positionJob?.cancel()
        playJob?.cancel()
        radioJob?.cancel()
        scope.cancel()
        mediaSession?.run {
            exoPlayer.removeListener(playerListener)
            exoPlayer.release()
            release()
            mediaSession = null
        }
        super.onDestroy()
    }

    private val playerListener = object : Player.Listener {
        override fun onIsPlayingChanged(isPlaying: Boolean) {
            updatePositionTicker(isPlaying)
            notifyPlayback()
        }

        override fun onPlaybackStateChanged(playbackState: Int) {
            isBuffering = playbackState == Player.STATE_BUFFERING
            if (playbackState == Player.STATE_READY) {
                engine.consecutiveErrors = 0
                engine.currentRetryCount = 0
            }
            notifyPlayback()
            if (playbackState == Player.STATE_ENDED) {
                handleTrackEnded()
            }
        }

        override fun onPlayerError(error: PlaybackException) {
            val current = engine.currentEntry() ?: run {
                isBuffering = false
                notifyPlayback()
                return
            }
            val recoverable =
                error.errorCode == PlaybackException.ERROR_CODE_IO_NETWORK_CONNECTION_FAILED ||
                    error.errorCode == PlaybackException.ERROR_CODE_IO_NETWORK_CONNECTION_TIMEOUT ||
                    error.errorCode == PlaybackException.ERROR_CODE_IO_BAD_HTTP_STATUS ||
                    error.errorCode == PlaybackException.ERROR_CODE_IO_UNSPECIFIED ||
                    error.errorCode == PlaybackException.ERROR_CODE_PARSING_CONTAINER_MALFORMED
            handleFailure(
                entry = current,
                resumePositionMs = lastKnownPositionMs.coerceAtLeast(0L),
                recoverable = recoverable,
                message = error.localizedMessage ?: "Playback failed",
            )
        }
    }

    private fun updatePositionTicker(playing: Boolean) {
        positionJob?.cancel()
        if (!playing) return
        positionJob = scope.launch {
            while (true) {
                val pos = exoPlayer.currentPosition.coerceAtLeast(0L)
                lastKnownPositionMs = pos
                val dur = exoPlayer.duration.coerceAtLeast(0L)
                listeners.forEach { it.onPositionChanged(pos, dur) }
                delay(500L)
            }
        }
    }

    private fun handleTrackEnded() {
        if (engine.repeatMode == AeriRepeat.ONE) {
            exoPlayer.seekTo(0L)
            exoPlayer.play()
            return
        }
        skipNext(fromUser = false)
    }

    private fun handleFailure(
        entry: AeriQueueEntry,
        resumePositionMs: Long,
        recoverable: Boolean,
        message: String,
    ) {
        if (engine.currentEntry()?.queueId != entry.queueId) return
        val backoff = engine.nextRetryBackoffMs(recoverable)
        if (backoff != null) {
            isBuffering = true
            notifyPlayback()
            playJob?.cancel()
            playJob = scope.launch {
                delay(backoff)
                resolveAndPlay(entry, resumePositionMs)
            }
            return
        }

        isBuffering = false
        notifyPlayback()
        listeners.forEach { it.onError(message) }
        if (engine.shouldSkipAfterFailure()) {
            lastKnownPositionMs = 0L
            notifyMetadata()
            notifyQueue()
            startCurrentEntry(fetchRadioIfSingle = false)
        }
    }

    fun playTrack(track: Track, contextQueue: List<Track>? = null) {
        playJob?.cancel()
        radioJob?.cancel()
        engine.setQueue(track, contextQueue)
        lastKnownPositionMs = 0L
        notifyMetadata()
        notifyQueue()
        startCurrentEntry(fetchRadioIfSingle = (contextQueue?.size ?: 1) == 1)
    }

    fun restoreQueue(
        entries: List<AeriQueueEntry>,
        originalEntries: List<AeriQueueEntry>,
        currentQueueId: String?,
        index: Int,
        shuffle: Boolean,
        repeat: AeriRepeat,
    ) {
        if (entries.isEmpty()) return
        playJob?.cancel()
        radioJob?.cancel()
        engine.restore(entries, originalEntries, currentQueueId, index, shuffle, repeat)
        notifyMetadata()
        notifyQueue()
        notifyPlayback()
    }

    fun playNext(track: Track) {
        val wasEmpty = engine.queue.isEmpty() || engine.currentEntry() == null
        engine.playNext(track)
        notifyQueue()
        if (wasEmpty) {
            notifyMetadata()
            startCurrentEntry(fetchRadioIfSingle = true)
        }
    }

    fun addToQueue(track: Track) {
        val wasEmpty = engine.queue.isEmpty() || engine.currentEntry() == null
        engine.addToQueue(track)
        notifyQueue()
        if (wasEmpty) {
            notifyMetadata()
            startCurrentEntry(fetchRadioIfSingle = true)
        }
    }

    fun removeAt(index: Int) {
        when (engine.removeAt(index)) {
            AeriQueueEngine.RemoveOutcome.UNCHANGED -> return
            AeriQueueEngine.RemoveOutcome.QUEUE_UPDATED -> notifyQueue()
            AeriQueueEngine.RemoveOutcome.PLAY_CURRENT -> {
                lastKnownPositionMs = 0L
                notifyMetadata()
                notifyQueue()
                startCurrentEntry(fetchRadioIfSingle = false)
            }
            AeriQueueEngine.RemoveOutcome.STOP_PLAYBACK -> {
                playJob?.cancel()
                radioJob?.cancel()
                isBuffering = false
                lastKnownPositionMs = 0L
                exoPlayer.stop()
                exoPlayer.clearMediaItems()
                notifyMetadata()
                notifyQueue()
                notifyPlayback()
            }
        }
    }

    fun moveItem(fromIndex: Int, toIndex: Int) {
        if (engine.moveItem(fromIndex, toIndex)) {
            notifyQueue()
        }
    }

    fun jumpTo(index: Int) {
        if (index !in engine.queue.indices) return
        playJob?.cancel()
        engine.queueIndex = index
        engine.consecutiveErrors = 0
        engine.currentRetryCount = 0
        lastKnownPositionMs = 0L
        notifyMetadata()
        notifyQueue()
        startCurrentEntry(fetchRadioIfSingle = false)
    }

    fun clearUpcoming() {
        radioJob?.cancel()
        if (engine.clearUpcoming()) {
            notifyQueue()
        }
    }

    fun setShuffle(enabled: Boolean) {
        if (engine.setShuffle(enabled)) {
            notifyQueue()
        }
        notifyPlayback()
    }

    fun setRepeat(mode: AeriRepeat) {
        engine.repeatMode = mode
        notifyPlayback()
    }

    fun play() {
        if (exoPlayer.playbackState == Player.STATE_IDLE && engine.currentEntry() != null) {
            startCurrentEntry(fetchRadioIfSingle = false)
        } else {
            exoPlayer.play()
        }
    }

    fun pause() {
        exoPlayer.pause()
    }

    fun toggle() {
        if (exoPlayer.isPlaying) pause() else play()
    }

    fun seekTo(ms: Long) {
        lastKnownPositionMs = ms.coerceAtLeast(0L)
        exoPlayer.seekTo(lastKnownPositionMs)
        val dur = exoPlayer.duration.coerceAtLeast(0L)
        listeners.forEach { it.onPositionChanged(lastKnownPositionMs, dur) }
    }

    fun getVolume(): Float = exoPlayer.volume

    fun setVolume(volume: Float) {
        exoPlayer.volume = volume.coerceIn(0f, 1f)
    }

    fun hasNext(): Boolean = engine.hasNext()

    fun skipNext(fromUser: Boolean) {
        if (!engine.advanceNext()) {
            if (!fromUser) {
                isBuffering = false
                notifyPlayback()
            }
            return
        }
        playJob?.cancel()
        lastKnownPositionMs = 0L
        notifyMetadata()
        notifyQueue()
        startCurrentEntry(fetchRadioIfSingle = false)
    }

    fun skipPrevious() {
        val pos = exoPlayer.currentPosition.coerceAtLeast(0L)
        when (engine.movePrevious(pos)) {
            AeriQueueEngine.PreviousOutcome.NO_OP -> return
            AeriQueueEngine.PreviousOutcome.SEEK_START -> seekTo(0L)
            AeriQueueEngine.PreviousOutcome.PLAY_CURRENT -> {
                playJob?.cancel()
                lastKnownPositionMs = 0L
                notifyMetadata()
                notifyQueue()
                startCurrentEntry(fetchRadioIfSingle = false)
            }
        }
    }

    private fun startCurrentEntry(fetchRadioIfSingle: Boolean) {
        val entry = engine.currentEntry() ?: return
        isBuffering = true
        exoPlayer.stop()
        exoPlayer.clearMediaItems()
        notifyPlayback()

        playJob?.cancel()
        playJob = scope.launch {
            resolveAndPlay(entry, resumePositionMs = 0L)
        }

        if (fetchRadioIfSingle) {
            val generation = engine.radioGeneration
            radioJob?.cancel()
            radioJob = scope.launch {
                try {
                    val radioTracks = RustCore.radio(entry.track.id)
                    if (engine.appendRadio(generation, entry.queueId, radioTracks)) {
                        notifyQueue()
                    }
                } catch (_: Throwable) {
                }
            }
        }
    }

    private suspend fun resolveAndPlay(entry: AeriQueueEntry, resumePositionMs: Long) {
        try {
            val stream = RustCore.streamUrl(entry.track.id)
            if (engine.currentEntry()?.queueId != entry.queueId) return
            val mediaItem = MediaItem.Builder()
                .setMediaId(entry.track.id)
                .setUri(stream.url)
                .setMediaMetadata(buildMetadata(entry.track))
                .build()

            exoPlayer.setMediaItem(mediaItem, resumePositionMs)
            exoPlayer.prepare()
            exoPlayer.play()
        } catch (e: Throwable) {
            if (engine.currentEntry()?.queueId != entry.queueId) return
            val recoverable = e is IOException ||
                (e.message?.contains("timeout", ignoreCase = true) == true) ||
                (e.message?.contains("network", ignoreCase = true) == true) ||
                (e.message?.contains("http", ignoreCase = true) == true)
            handleFailure(
                entry = entry,
                resumePositionMs = resumePositionMs,
                recoverable = recoverable,
                message = e.message ?: "Stream resolution failed",
            )
        }
    }

    private fun buildMetadata(track: Track): MediaMetadata = MediaMetadata.Builder()
        .setTitle(track.title.ifEmpty { "Loading..." })
        .setArtist(track.artist)
        .setAlbumTitle(track.album)
        .apply {
            if (track.thumbUrl.isNotEmpty()) {
                setArtworkUri(Uri.parse(track.thumbUrl))
            }
        }
        .build()

    fun snapshotMetadata(): Map<String, Any?> = mapOf(
        "track" to engine.currentEntry()?.let(::entryMap),
    )

    fun snapshotQueue(): Map<String, Any?> = mapOf(
        "queue" to engine.queue.map(::entryMap),
        "originalQueue" to engine.originalQueue.map(::entryMap),
        "currentQueueId" to engine.currentEntry()?.queueId,
        "queueIndex" to engine.queueIndex,
    )

    fun snapshotPlayback(): Map<String, Any?> = mapOf(
        "available" to RustCore.isAvailable,
        "isPlaying" to exoPlayer.isPlaying,
        "isBuffering" to isBuffering,
        "shuffle" to engine.shuffleEnabled,
        "repeat" to when (engine.repeatMode) {
            AeriRepeat.ONE -> "one"
            AeriRepeat.ALL -> "all"
            AeriRepeat.OFF -> "off"
        },
        "volume" to exoPlayer.volume,
        "positionMs" to exoPlayer.currentPosition.coerceAtLeast(0L),
        "durationMs" to exoPlayer.duration.coerceAtLeast(0L),
    )

    private fun entryMap(entry: AeriQueueEntry): Map<String, Any?> = mapOf(
        "queueId" to entry.queueId,
        "id" to entry.track.id,
        "title" to entry.track.title,
        "artist" to entry.track.artist,
        "album" to entry.track.album,
        "durationSec" to entry.track.durationSec,
        "thumbUrl" to entry.track.thumbUrl,
    )

    private fun toPlayerRepeat(mode: AeriRepeat): Int = when (mode) {
        AeriRepeat.ONE -> Player.REPEAT_MODE_ONE
        AeriRepeat.ALL -> Player.REPEAT_MODE_ALL
        AeriRepeat.OFF -> Player.REPEAT_MODE_OFF
    }

    private fun fromPlayerRepeat(mode: Int): AeriRepeat = when (mode) {
        Player.REPEAT_MODE_ONE -> AeriRepeat.ONE
        Player.REPEAT_MODE_ALL -> AeriRepeat.ALL
        else -> AeriRepeat.OFF
    }

    private fun notifyMetadata() {
        listeners.forEach { it.onMetadataChanged() }
    }

    private fun notifyQueue() {
        listeners.forEach { it.onQueueChanged() }
    }

    private fun notifyPlayback() {
        listeners.forEach { it.onPlaybackChanged() }
    }

    companion object {
        @Volatile
        var instance: AeriPlaybackService? = null
            private set

        private val listeners = CopyOnWriteArraySet<StateListener>()

        fun addListener(listener: StateListener) {
            listeners.add(listener)
        }

        fun removeListener(listener: StateListener) {
            listeners.remove(listener)
        }
    }
}
