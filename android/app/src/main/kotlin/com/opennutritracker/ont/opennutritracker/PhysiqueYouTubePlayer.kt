// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.
package com.opennutritracker.ont.opennutritracker

import android.annotation.SuppressLint
import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.view.View
import android.webkit.JavascriptInterface
import android.webkit.RenderProcessGoneDetail
import android.webkit.WebResourceRequest
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.Toast
import androidx.fragment.app.FragmentActivity
import androidx.lifecycle.DefaultLifecycleObserver
import androidx.lifecycle.LifecycleOwner
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory

/**
 * YouTube inside the app: its own embedded player, and its own mobile site to
 * search in. Both are YouTube's pages as they are, ads included, and only play
 * while they are on the screen, as its terms ask. For `youtube_surface.dart`.
 */
object PhysiqueYouTubePlayer {
    /** What was shared to the app and not yet picked up by Dart. */
    var shared: String? = null

    fun attach(activity: FragmentActivity, engine: FlutterEngine) {
        val messenger = engine.dartExecutor.binaryMessenger
        engine.platformViewsController.registry.registerViewFactory(
            "physiqueos/youtube-view",
            object : PlatformViewFactory(StandardMessageCodec.INSTANCE) {
                override fun create(context: Context, id: Int, args: Any?): PlatformView =
                    YouTubeView(activity, messenger, id, (args as? Map<*, *>)?.get("search") as? String)
            },
        )
        val channel = MethodChannel(messenger, "physiqueos/youtube-share")
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "take" -> {
                    result.success(shared)
                    shared = null
                }
                "tell" -> {
                    Toast.makeText(activity, call.arguments as String, Toast.LENGTH_LONG).show()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        activity.lifecycle.addObserver(object : DefaultLifecycleObserver {
            override fun onResume(owner: LifecycleOwner) {
                if (shared != null) channel.invokeMethod("shared", null)
            }
        })
    }
}

/**
 * Takes a link shared from YouTube and brings the app to the front. The main
 * activity cannot take it itself: Android would start a second one of it, and
 * with it a second app on the same storage, inside YouTube's task.
 */
class PhysiqueShareActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        PhysiqueYouTubePlayer.shared = intent.getStringExtra(Intent.EXTRA_TEXT)
        packageManager.getLaunchIntentForPackage(packageName)?.let(::startActivity)
        finish()
    }
}

/** The player, or with [search] YouTube's site with what was found. */
@SuppressLint("SetJavaScriptEnabled")
private class YouTubeView(
    private val activity: FragmentActivity,
    messenger: BinaryMessenger,
    id: Int,
    private val search: String?,
) : PlatformView, DefaultLifecycleObserver {

    private val channel = MethodChannel(messenger, "physiqueos/youtube-view/$id")
    private var web: WebView? = WebView(activity)

    init {
        web!!.apply {
            setBackgroundColor(android.graphics.Color.BLACK)
            settings.javaScriptEnabled = true
            settings.domStorageEnabled = true
            settings.allowFileAccess = false
            settings.allowContentAccess = false
            // The user's tap is on a Flutter button, which the page cannot see.
            settings.mediaPlaybackRequiresUserGesture = search != null
            webViewClient = Client()
            if (search == null) {
                addJavascriptInterface(Bridge(), "PhysiqueOS")
                // YouTube wants to know which app its player is in.
                val origin = "https://${activity.packageName}"
                loadDataWithBaseURL(
                    origin,
                    PLAYER.replace("ORIGIN", origin),
                    "text/html",
                    "utf-8",
                    null,
                )
            } else {
                loadUrl(
                    Uri.parse("https://m.youtube.com/results").buildUpon()
                        .appendQueryParameter("search_query", search)
                        .build().toString(),
                )
            }
        }
        channel.setMethodCallHandler { call, result ->
            val web = web
            when (call.method) {
                "load" -> run(
                    call.argument<String>("id"),
                    call.argument<Boolean>("isList") == true,
                    call.argument<Boolean>("play") == true,
                )
                "play" -> script("player.playVideo()")
                "pause" -> script("player.pauseVideo()")
                "next" -> script("player.nextVideo()")
                "previous" -> script("player.previousVideo()")
                "back" -> {
                    val canGoBack = web?.canGoBack() == true
                    if (canGoBack) web?.goBack()
                    return@setMethodCallHandler result.success(canGoBack)
                }
                else -> return@setMethodCallHandler result.notImplemented()
            }
            result.success(null)
        }
        activity.lifecycle.addObserver(this)
    }

    override fun getView(): View = web ?: View(activity)

    override fun dispose() {
        activity.lifecycle.removeObserver(this)
        channel.setMethodCallHandler(null)
        web?.destroy()
        web = null
    }

    /** It only plays while it can be seen. */
    override fun onPause(owner: LifecycleOwner) {
        if (search == null) script("player.pauseVideo()")
        web?.onPause()
    }

    override fun onResume(owner: LifecycleOwner) {
        web?.onResume()
    }

    private fun run(id: String?, isList: Boolean, play: Boolean) {
        // It goes into a script, so nothing but an id may.
        if (id == null || !ID.matches(id)) return
        script("show('$id', $isList, $play)")
    }

    private fun script(code: String) {
        web?.evaluateJavascript("if (window.player) { $code }", null)
    }

    private fun tell(what: String, value: Any?) {
        web?.post { if (web != null) channel.invokeMethod(what, value) }
    }

    /** All that a page can reach: it says how the player is, and gets nothing. */
    private inner class Bridge {
        @JavascriptInterface
        fun tell(what: String, value: Int) {
            if (what in EVENTS) this@YouTubeView.tell(what, value)
        }
    }

    private inner class Client : WebViewClient() {
        override fun shouldOverrideUrlLoading(
            view: WebView,
            request: WebResourceRequest,
        ): Boolean {
            if (!request.isForMainFrame) return false
            val url = request.url
            val isWeb = url.scheme == "https"
            if (search != null && isWeb && SITES.any { url.host == it || url.host?.endsWith(".$it") == true }) {
                return false
            }
            // Such as "Watch on YouTube", which opens that app.
            if (isWeb && request.hasGesture()) {
                try {
                    activity.startActivity(Intent(Intent.ACTION_VIEW, url))
                } catch (_: ActivityNotFoundException) {
                }
            }
            return true
        }

        /** The site changes its address without loading a page. */
        override fun doUpdateVisitedHistory(view: WebView, url: String?, isReload: Boolean) {
            if (search != null) tell("address", url)
        }

        /** Without this, a page that runs out of memory takes the app along. */
        override fun onRenderProcessGone(
            view: WebView,
            detail: RenderProcessGoneDetail,
        ): Boolean {
            tell("gone", null)
            return true
        }
    }

    private companion object {
        val ID = Regex("[A-Za-z0-9_-]{5,64}")
        val EVENTS = setOf("ready", "state", "problem")
        val SITES = listOf("youtube.com", "youtu.be", "accounts.google.com", "consent.google.com")

        /** https://developers.google.com/youtube/iframe_api_reference */
        const val PLAYER = """<!DOCTYPE html>
<html><head>
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="referrer" content="strict-origin-when-cross-origin">
<style>html,body{margin:0;height:100%;background:#000;overflow:hidden}
#player{width:100%;height:100%;border:0}</style>
</head><body><div id="player"></div><script>
var player = null, made = null;
function tell(what, value) { PhysiqueOS.tell(what, value); }
function onYouTubeIframeAPIReady() {
  made = new YT.Player('player', {
    width: '100%', height: '100%',
    playerVars: { playsinline: 1, rel: 0, origin: 'ORIGIN', widget_referrer: 'ORIGIN' },
    events: {
      onReady: function () { player = made; tell('ready', 0); },
      onStateChange: function (e) { tell('state', e.data); },
      onError: function (e) { tell('problem', e.data); }
    }
  });
}
function show(id, isList, play) {
  if (isList) {
    var list = { listType: 'playlist', list: id };
    play ? player.loadPlaylist(list) : player.cuePlaylist(list);
  } else {
    play ? player.loadVideoById(id) : player.cueVideoById(id);
  }
}
</script>
<script src="https://www.youtube.com/iframe_api" onerror="tell('problem', 0)"></script>
</body></html>"""
    }
}
