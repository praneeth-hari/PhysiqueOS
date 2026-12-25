package app.aeri.mobile

import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONObject

data class Track(
    val id: String,
    val title: String,
    val artist: String,
    val album: String? = null,
    val durationSec: Int? = null,
    val thumbUrl: String = ""
)

data class StreamInfo(
    val url: String,
    val mimeType: String,
    val itag: Int,
    val bitrate: Long?,
    val durationMs: Long,
    val isHls: Boolean,
    val userAgent: String
)

object RustCore {
    val isAvailable: Boolean = try {
        System.loadLibrary("aeri_core")
        nativeInit()
        true
    } catch (_: UnsatisfiedLinkError) {
        false
    }

    external fun nativeInit()
    external fun nativeSetCookie(cookie: String)
    external fun nativeHome(params: String): String
    external fun nativeSearch(query: String, filter: String): String
    external fun nativeBrowse(browseId: String): String
    external fun nativeRadio(videoId: String, playlistId: String): String
    external fun nativeStreamUrl(videoId: String): String
    external fun nativeLyrics(
        title: String,
        artist: String,
        album: String,
        durationSec: Int
    ): String

    private fun unwrap(raw: String): JSONObject {
        val root = JSONObject(raw)
        if (!root.optBoolean("ok", false)) {
            throw RuntimeException(root.optString("error", "Unknown Rust error"))
        }
        return root
    }

    private fun parseTrack(obj: JSONObject): Track = Track(
        id = obj.getString("id"),
        title = obj.getString("title"),
        artist = obj.optString("artist", ""),
        album = obj.optString("album", "").ifEmpty { null },
        durationSec = if (obj.isNull("duration_sec")) null else obj.optInt("duration_sec"),
        thumbUrl = obj.optString("thumb_url", "")
    )

    suspend fun homeRaw(params: String = ""): String = withContext(Dispatchers.IO) {
        unwrap(nativeHome(params)).getJSONObject("data").toString()
    }

    suspend fun searchRaw(query: String, filter: String = ""): String = withContext(Dispatchers.IO) {
        unwrap(nativeSearch(query, filter)).getJSONArray("data").toString()
    }

    suspend fun browseRaw(browseId: String): String = withContext(Dispatchers.IO) {
        unwrap(nativeBrowse(browseId)).getJSONObject("data").toString()
    }

    suspend fun radio(videoId: String, playlistId: String = ""): List<Track> =
        withContext(Dispatchers.IO) {
            val arr = unwrap(nativeRadio(videoId, playlistId)).getJSONArray("data")
            buildList {
                for (i in 0 until arr.length()) {
                    add(parseTrack(arr.getJSONObject(i)))
                }
            }
        }

    suspend fun streamUrl(videoId: String): StreamInfo = withContext(Dispatchers.IO) {
        val d = unwrap(nativeStreamUrl(videoId)).getJSONObject("data")
        StreamInfo(
            url = d.getString("url"),
            mimeType = d.optString("mime_type", "audio/mp4"),
            itag = d.optInt("itag", 140),
            bitrate = if (d.isNull("bitrate")) null else d.optLong("bitrate"),
            durationMs = d.optLong("duration_ms", 0L),
            isHls = d.optBoolean("is_hls", false),
            userAgent = d.optString("user_agent", "")
        )
    }

    suspend fun lyricsRaw(
        title: String,
        artist: String,
        album: String,
        durationSec: Int
    ): String = withContext(Dispatchers.IO) {
        unwrap(nativeLyrics(title, artist, album, durationSec)).getJSONObject("data").toString()
    }
}
