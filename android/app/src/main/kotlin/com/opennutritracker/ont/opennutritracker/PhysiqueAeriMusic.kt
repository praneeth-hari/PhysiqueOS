package com.opennutritracker.ont.opennutritracker

import android.app.Dialog
import android.content.ComponentName
import android.graphics.Color
import android.view.Gravity
import android.view.ViewGroup
import android.webkit.CookieManager
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView
import androidx.lifecycle.DefaultLifecycleObserver
import androidx.lifecycle.LifecycleOwner
import androidx.media3.session.MediaController
import androidx.media3.session.SessionToken
import app.aeri.mobile.RustCore
import app.aeri.mobile.Track
import com.google.common.util.concurrent.ListenableFuture
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch

/**
 * Thin MethodChannel bridge between Flutter (`ChannelAeriMusic`) and
 * [AeriPlaybackService] + [RustCore]. Safe across [MainActivity] destruction.
 */
class PhysiqueAeriMusic(
    private val activity: FlutterFragmentActivity,
    messenger: BinaryMessenger,
) : DefaultLifecycleObserver, AeriPlaybackService.StateListener {
    private val app = activity.applicationContext
    private val channel = MethodChannel(messenger, "physiqueos/aeri-music")
    private val cookieStore = AeriCookieStore(app)
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main)

    private var controllerFuture: ListenableFuture<MediaController>? = null
    private val pendingActions = mutableListOf<(AeriPlaybackService) -> Unit>()
    private var isDestroyed = false

    init {
        activity.lifecycle.addObserver(this)
        AeriPlaybackService.addListener(this)
        if (RustCore.isAvailable) {
            cookieStore.readCookie()?.let { RustCore.nativeSetCookie(it) }
        }
        channel.setMethodCallHandler(::onCall)
    }

    override fun onDestroy(owner: LifecycleOwner) {
        isDestroyed = true
        pendingActions.clear()
        AeriPlaybackService.removeListener(this)
        channel.setMethodCallHandler(null)
        scope.cancel()
        controllerFuture?.let(MediaController::releaseFuture)
        controllerFuture = null
    }

    override fun onMetadataChanged() {
        if (isDestroyed) return
        val svc = AeriPlaybackService.instance ?: return
        channel.invokeMethod("metadata", svc.snapshotMetadata())
    }

    override fun onQueueChanged() {
        if (isDestroyed) return
        val svc = AeriPlaybackService.instance ?: return
        channel.invokeMethod("queue", svc.snapshotQueue())
    }

    override fun onPlaybackChanged() {
        if (isDestroyed) return
        val svc = AeriPlaybackService.instance ?: return
        channel.invokeMethod("playback", svc.snapshotPlayback())
    }

    override fun onPositionChanged(positionMs: Long, durationMs: Long) {
        if (isDestroyed) return
        channel.invokeMethod(
            "position",
            mapOf("positionMs" to positionMs, "durationMs" to durationMs),
        )
    }

    override fun onError(message: String) {
        if (isDestroyed) return
        channel.invokeMethod("error", message)
    }

    private fun withService(
        result: MethodChannel.Result? = null,
        action: (AeriPlaybackService) -> Unit,
    ) {
        if (isDestroyed) {
            result?.error("destroyed", "Activity destroyed", null)
            return
        }
        val running = AeriPlaybackService.instance
        if (running != null) {
            action(running)
            result?.success(null)
            return
        }
        pendingActions.add { svc ->
            action(svc)
            result?.success(null)
        }
        if (controllerFuture != null) return
        val future = MediaController.Builder(
            app,
            SessionToken(app, ComponentName(app, AeriPlaybackService::class.java)),
        ).buildAsync()
        controllerFuture = future
        future.addListener({
            if (isDestroyed) {
                pendingActions.clear()
                return@addListener
            }
            val connected = runCatching { future.get() }.getOrNull()
            val svc = AeriPlaybackService.instance
            if (connected != null && svc != null) {
                val actions = pendingActions.toList()
                pendingActions.clear()
                actions.forEach { it(svc) }
            } else {
                pendingActions.clear()
                controllerFuture = null
            }
        }, app.mainExecutor)
    }

    private fun onCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "isAvailable" -> result.success(RustCore.isAvailable)
            "snapshot" -> {
                val svc = AeriPlaybackService.instance
                result.success(
                    mapOf(
                        "available" to RustCore.isAvailable,
                        "metadata" to (svc?.snapshotMetadata() ?: mapOf("track" to null)),
                        "queue" to (
                            svc?.snapshotQueue() ?: mapOf(
                                "queue" to emptyList<Any>(),
                                "originalQueue" to emptyList<Any>(),
                                "currentQueueId" to null,
                                "queueIndex" to -1,
                            )
                        ),
                        "playback" to (
                            svc?.snapshotPlayback() ?: mapOf(
                                "available" to RustCore.isAvailable,
                                "isPlaying" to false,
                                "isBuffering" to false,
                                "shuffle" to false,
                                "repeat" to "off",
                                "volume" to 1.0f,
                                "positionMs" to 0L,
                                "durationMs" to 0L,
                            )
                        ),
                    ),
                )
            }
            "getCookie" -> result.success(cookieStore.readCookie())
            "setCookie" -> {
                val cookie = call.argument<String>("cookie")?.trim().orEmpty()
                cookieStore.writeCookie(cookie)
                if (RustCore.isAvailable) RustCore.nativeSetCookie(cookie)
                result.success(null)
            }
            "signIn" -> showSignInDialog(result)
            "signOut" -> {
                cookieStore.clearSession()
                if (RustCore.isAvailable) RustCore.nativeSetCookie("")
                result.success(null)
            }
            "home" -> runAsync(result) {
                requireAvailable()
                RustCore.homeRaw(call.argument<String>("params").orEmpty())
            }
            "search" -> runAsync(result) {
                requireAvailable()
                val query = call.argument<String>("query").orEmpty()
                val filter = call.argument<String>("filter").orEmpty()
                RustCore.searchRaw(query, filter)
            }
            "browse" -> runAsync(result) {
                requireAvailable()
                RustCore.browseRaw(call.argument<String>("browseId").orEmpty())
            }
            "lyrics" -> runAsync(result) {
                requireAvailable()
                RustCore.lyricsRaw(
                    title = call.argument<String>("title").orEmpty(),
                    artist = call.argument<String>("artist").orEmpty(),
                    album = call.argument<String>("album").orEmpty(),
                    durationSec = call.argument<Number>("durationSec")?.toInt() ?: 0,
                )
            }
            "playTrack" -> {
                if (!RustCore.isAvailable) {
                    result.error("aeri-unavailable", "libaeri_core.so is not available on this ABI", null)
                    return
                }
                val trackMap = call.argument<Map<*, *>>("track")
                if (trackMap == null) {
                    result.error("invalid-args", "Missing track", null)
                    return
                }
                val track = trackFromMap(trackMap)
                val queueList = call.argument<List<*>>("queue")
                    ?.mapNotNull { it as? Map<*, *> }
                    ?.map(::trackFromMap)
                withService(result) { it.playTrack(track, queueList) }
            }
            "playNext" -> {
                val trackMap = call.argument<Map<*, *>>("track") ?: run {
                    result.error("invalid-args", "Missing track", null)
                    return
                }
                withService(result) { it.playNext(trackFromMap(trackMap)) }
            }
            "addToQueue" -> {
                val trackMap = call.argument<Map<*, *>>("track") ?: run {
                    result.error("invalid-args", "Missing track", null)
                    return
                }
                withService(result) { it.addToQueue(trackFromMap(trackMap)) }
            }
            "removeAt" -> {
                val index = call.argument<Number>("index")?.toInt() ?: -1
                AeriPlaybackService.instance?.removeAt(index)
                result.success(null)
            }
            "moveItem" -> {
                val from = call.argument<Number>("from")?.toInt() ?: -1
                val to = call.argument<Number>("to")?.toInt() ?: -1
                AeriPlaybackService.instance?.moveItem(from, to)
                result.success(null)
            }
            "jumpTo" -> {
                val index = call.argument<Number>("index")?.toInt() ?: -1
                AeriPlaybackService.instance?.jumpTo(index)
                result.success(null)
            }
            "clearUpcoming" -> {
                AeriPlaybackService.instance?.clearUpcoming()
                result.success(null)
            }
            "restoreQueue" -> {
                val entries = parseEntries(call.argument<List<*>>("entries"))
                val originalEntries = parseEntries(call.argument<List<*>>("originalEntries"))
                val currentQueueId = call.argument<String>("currentQueueId")
                val index = call.argument<Number>("index")?.toInt() ?: 0
                val shuffle = call.argument<Boolean>("shuffle") == true
                val repeat = when (call.argument<String>("repeat")) {
                    "one" -> AeriRepeat.ONE
                    "all" -> AeriRepeat.ALL
                    else -> AeriRepeat.OFF
                }
                if (entries.isNotEmpty()) {
                    withService(result) {
                        it.restoreQueue(entries, originalEntries, currentQueueId, index, shuffle, repeat)
                    }
                } else {
                    result.success(null)
                }
            }
            "setShuffle" -> {
                val enabled = call.argument<Boolean>("enabled") == true
                withService(result) { it.setShuffle(enabled) }
            }
            "setRepeat" -> {
                val mode = when (call.argument<String>("mode")) {
                    "one" -> AeriRepeat.ONE
                    "all" -> AeriRepeat.ALL
                    else -> AeriRepeat.OFF
                }
                withService(result) { it.setRepeat(mode) }
            }
            "getVolume" -> result.success(AeriPlaybackService.instance?.getVolume()?.toDouble() ?: 1.0)
            "setVolume" -> {
                val volume = (call.argument<Number>("volume")?.toFloat() ?: 1f)
                AeriPlaybackService.instance?.setVolume(volume)
                result.success(null)
            }
            "play" -> withService(result) { it.play() }
            "pause" -> {
                AeriPlaybackService.instance?.pause()
                result.success(null)
            }
            "toggle" -> withService(result) { it.toggle() }
            "next" -> {
                AeriPlaybackService.instance?.skipNext(fromUser = true)
                result.success(null)
            }
            "previous" -> {
                AeriPlaybackService.instance?.skipPrevious()
                result.success(null)
            }
            "seekTo" -> {
                val ms = call.argument<Number>("positionMs")?.toLong() ?: 0L
                AeriPlaybackService.instance?.seekTo(ms)
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun parseEntries(raw: List<*>?): List<AeriQueueEntry> = raw
        ?.mapNotNull { it as? Map<*, *> }
        ?.map { map ->
            AeriQueueEntry(
                queueId = (map["queueId"] as? String).orEmpty(),
                track = trackFromMap(map),
            )
        }
        ?.filter { it.queueId.isNotEmpty() && it.track.id.isNotEmpty() }
        .orEmpty()

    private fun requireAvailable() {
        if (!RustCore.isAvailable) {
            throw IllegalStateException("libaeri_core.so is not available on this ABI")
        }
    }

    private fun runAsync(result: MethodChannel.Result, block: suspend () -> Any?) {
        scope.launch {
            try {
                result.success(block())
            } catch (e: Throwable) {
                result.error("aeri-error", e.message ?: "Unknown Aeri error", null)
            }
        }
    }

    private fun showSignInDialog(result: MethodChannel.Result) {
        var finished = false
        fun finish(signedIn: Boolean) {
            if (finished) return
            finished = true
            result.success(signedIn)
        }

        val dialog = Dialog(activity, android.R.style.Theme_DeviceDefault_NoActionBar_Fullscreen)
        val root = LinearLayout(activity).apply {
            orientation = LinearLayout.VERTICAL
            layoutParams = ViewGroup.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT,
            )
        }

        lateinit var webView: WebView
        fun tryCaptureCookie(): Boolean {
            val cookies = CookieManager.getInstance().getCookie("https://music.youtube.com").orEmpty()
            if (cookies.contains("SAPISID") || cookies.contains("__Secure-3PAPISID")) {
                cookieStore.writeCookie(cookies)
                if (RustCore.isAvailable) RustCore.nativeSetCookie(cookies)
                dialog.dismiss()
                finish(true)
                return true
            }
            return false
        }

        val topBar = LinearLayout(activity).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setBackgroundColor(Color.parseColor("#16161E"))
            setPadding(16, 12, 16, 12)
        }
        val closeButton = Button(activity).apply {
            text = "Close"
            setOnClickListener { dialog.dismiss() }
        }
        val title = TextView(activity).apply {
            text = "Sign in to YouTube Music"
            setTextColor(Color.WHITE)
            textSize = 16f
            gravity = Gravity.CENTER
            layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)
        }
        val doneButton = Button(activity).apply {
            text = "Done"
            setOnClickListener { tryCaptureCookie() }
        }
        topBar.addView(closeButton)
        topBar.addView(title)
        topBar.addView(doneButton)

        webView = WebView(activity).apply {
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                0,
                1f,
            )
            settings.javaScriptEnabled = true
            settings.domStorageEnabled = true
            CookieManager.getInstance().setAcceptCookie(true)
            CookieManager.getInstance().setAcceptThirdPartyCookies(this, true)
            webViewClient = object : WebViewClient() {
                override fun onPageFinished(view: WebView?, url: String?) {
                    if (url?.startsWith("https://music.youtube.com") == true) {
                        tryCaptureCookie()
                    }
                }
            }
            loadUrl("https://accounts.google.com/ServiceLogin?continue=https%3A%2F%2Fmusic.youtube.com%2F")
        }

        root.addView(topBar)
        root.addView(webView)
        dialog.setContentView(root)
        dialog.setOnDismissListener {
            webView.destroy()
            finish(false)
        }
        dialog.show()
    }

    private fun trackFromMap(map: Map<*, *>): Track = Track(
        id = map["id"] as String,
        title = map["title"] as String,
        artist = (map["artist"] as? String).orEmpty(),
        album = map["album"] as? String,
        durationSec = (map["durationSec"] as? Number)?.toInt(),
        thumbUrl = (map["thumbUrl"] as? String).orEmpty(),
    )
}
