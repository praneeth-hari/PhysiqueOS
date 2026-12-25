package com.opennutritracker.ont.opennutritracker

import app.aeri.mobile.Track
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class AeriQueueEngineTest {
    private fun track(id: String) = Track(id = id, title = "Title $id", artist = "Artist $id")

    @Test
    fun clearUpcoming_preservesPastAndCurrent_andRejectsStaleRadio() {
        val engine = AeriQueueEngine()
        engine.setQueue(track("a"), listOf(track("a"), track("b"), track("c")))
        val gen = engine.radioGeneration
        val ownerId = engine.currentEntry()!!.queueId

        assertTrue(engine.advanceNext()) // now at b
        assertTrue(engine.clearUpcoming())

        assertEquals(listOf("a", "b"), engine.queue.map { it.track.id })
        assertEquals(1, engine.queueIndex)
        assertEquals(listOf("a", "b"), engine.originalQueue.map { it.track.id })
        assertFalse(engine.appendRadio(gen, ownerId, listOf(track("d"))))
    }

    @Test
    fun removeAt_lastCurrentTrack_stopsWhenRepeatOff_andWrapsWhenRepeatAll() {
        val engine = AeriQueueEngine()
        engine.setQueue(track("b"), listOf(track("a"), track("b")))
        engine.repeatMode = AeriRepeat.OFF

        val outcome = engine.removeAt(1)
        assertEquals(AeriQueueEngine.RemoveOutcome.STOP_PLAYBACK, outcome)
        assertEquals(-1, engine.queueIndex)
        assertNull(engine.currentEntry())

        val engineAll = AeriQueueEngine()
        engineAll.setQueue(track("b"), listOf(track("a"), track("b")))
        engineAll.repeatMode = AeriRepeat.ALL
        assertEquals(AeriQueueEngine.RemoveOutcome.PLAY_CURRENT, engineAll.removeAt(1))
        assertEquals(0, engineAll.queueIndex)
        assertEquals("a", engineAll.currentEntry()?.track?.id)
    }

    @Test
    fun duplicateTracks_getDistinctQueueIds_andRestorePreservesOriginalOrder() {
        val engine = AeriQueueEngine()
        val tracks = listOf(track("a"), track("b"), track("c"), track("a"), track("e"))
        engine.setQueue(tracks.first(), tracks)
        val firstId = engine.queue[0].queueId
        val dupId = engine.queue[3].queueId
        assertFalse(firstId == dupId)

        engine.setShuffle(true)
        val snapshotEntries = engine.queue.toList()
        val snapshotOriginal = engine.originalQueue.toList()

        val restored = AeriQueueEngine()
        restored.restore(
            entries = snapshotEntries,
            originalEntries = snapshotOriginal,
            currentQueueId = firstId,
            index = 0,
            shuffle = true,
            repeat = AeriRepeat.OFF,
        )
        restored.setShuffle(false)
        assertEquals(listOf("a", "b", "c", "a", "e"), restored.queue.map { it.track.id })
        assertEquals(0, restored.queueIndex)
    }

    @Test
    fun retryAndSkipBounds_preventEndlessLoops() {
        val engine = AeriQueueEngine()
        engine.setQueue(track("a"), listOf(track("a"), track("b")))
        assertEquals(500L, engine.nextRetryBackoffMs(true))
        assertEquals(1500L, engine.nextRetryBackoffMs(true))
        assertNull(engine.nextRetryBackoffMs(true))
        assertNull(engine.nextRetryBackoffMs(false))

        assertTrue(engine.shouldSkipAfterFailure())
        assertTrue(engine.advanceNext())
        assertFalse(engine.shouldSkipAfterFailure())
    }
}
