// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.
package com.opennutritracker.ont.opennutritracker

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.SoundPool
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Plays PhysiqueOS's short sounds for `AppSounds` in Dart, at the phone's
 * system volume. It never asks for audio focus, so music goes on playing.
 *
 * One pool for the life of the process: the activity can be recreated.
 */
object PhysiqueSounds {
    private const val CHANNEL = "physiqueos/sounds"

    private var pool: SoundPool? = null
    private var sounds = emptyMap<String, Int>()

    fun attach(context: Context, messenger: BinaryMessenger) {
        val app = context.applicationContext
        val pool = pool ?: load(app).also { pool = it }
        val audio = app.getSystemService(AudioManager::class.java)
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            val sound = sounds[call.method]
            if (sound == null) {
                result.notImplemented()
                return@setMethodCallHandler
            }
            // Silent and vibrate mean no sounds, on every make of phone.
            if (audio?.ringerMode == AudioManager.RINGER_MODE_NORMAL) {
                pool.play(sound, 1f, 1f, 0, 0, 1f)
            }
            result.success(null)
        }
    }

    private fun load(context: Context): SoundPool {
        val pool = SoundPool.Builder()
            .setMaxStreams(3)
            .setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build(),
            )
            .build()
        sounds = mapOf(
            "tap" to pool.load(context, R.raw.physiqueos_tap, 1),
            "setDone" to pool.load(context, R.raw.physiqueos_set_done, 1),
            "workoutDone" to pool.load(context, R.raw.physiqueos_workout_done, 1),
        )
        return pool
    }
}
