package com.opennutritracker.ont.opennutritracker

import app.aeri.mobile.Track
import java.util.UUID

data class AeriQueueEntry(
    val queueId: String,
    val track: Track,
)

enum class AeriRepeat { OFF, ALL, ONE }

/**
 * Pure, framework-free queue & retry state machine for [AeriPlaybackService]
 * so queue semantics, shuffle/repeat, and retry bounds can be unit tested
 * directly on the JVM.
 */
class AeriQueueEngine {
    val queue = mutableListOf<AeriQueueEntry>()
    val originalQueue = mutableListOf<AeriQueueEntry>()
    var queueIndex: Int = -1
    var shuffleEnabled: Boolean = false
    var repeatMode: AeriRepeat = AeriRepeat.OFF
    var radioGeneration: Long = 0L
        private set
    var consecutiveErrors: Int = 0
    var currentRetryCount: Int = 0

    fun currentEntry(): AeriQueueEntry? = queue.getOrNull(queueIndex)

    fun setQueue(track: Track, contextQueue: List<Track>? = null): AeriQueueEntry {
        radioGeneration++
        val source = contextQueue?.takeIf { it.isNotEmpty() } ?: listOf(track)
        val entries = source.map { AeriQueueEntry(UUID.randomUUID().toString(), it) }
        val startIndex = entries.indexOfFirst { it.track.id == track.id }.coerceAtLeast(0)

        originalQueue.clear()
        originalQueue.addAll(entries)

        queue.clear()
        if (shuffleEnabled && entries.size > 1) {
            val current = entries[startIndex]
            val rest = entries.filterIndexed { idx, _ -> idx != startIndex }.shuffled()
            queue.add(current)
            queue.addAll(rest)
            queueIndex = 0
        } else {
            queue.addAll(entries)
            queueIndex = startIndex
        }
        consecutiveErrors = 0
        currentRetryCount = 0
        return queue[queueIndex]
    }

    fun restore(
        entries: List<AeriQueueEntry>,
        originalEntries: List<AeriQueueEntry>,
        currentQueueId: String?,
        index: Int,
        shuffle: Boolean,
        repeat: AeriRepeat,
    ) {
        if (entries.isEmpty()) return
        radioGeneration++
        originalQueue.clear()
        originalQueue.addAll(if (originalEntries.isNotEmpty()) originalEntries else entries)
        queue.clear()
        queue.addAll(entries)
        val matched = if (!currentQueueId.isNullOrEmpty()) {
            queue.indexOfFirst { it.queueId == currentQueueId }
        } else {
            -1
        }
        queueIndex = if (matched >= 0) matched else index.coerceIn(0, entries.lastIndex)
        shuffleEnabled = shuffle
        repeatMode = repeat
        consecutiveErrors = 0
        currentRetryCount = 0
    }

    fun playNext(track: Track): AeriQueueEntry {
        val entry = AeriQueueEntry(UUID.randomUUID().toString(), track)
        if (queue.isEmpty() || queueIndex !in queue.indices) {
            return setQueue(track)
        }
        queue.add(queueIndex + 1, entry)
        val origCurrentId = currentEntry()?.queueId
        val origIdx = originalQueue.indexOfFirst { it.queueId == origCurrentId }
        if (origIdx >= 0) {
            originalQueue.add(origIdx + 1, entry)
        } else {
            originalQueue.add(entry)
        }
        return entry
    }

    fun addToQueue(track: Track): AeriQueueEntry {
        val entry = AeriQueueEntry(UUID.randomUUID().toString(), track)
        if (queue.isEmpty() || queueIndex !in queue.indices) {
            return setQueue(track)
        }
        queue.add(entry)
        originalQueue.add(entry)
        return entry
    }

    fun appendRadio(generation: Long, ownerQueueId: String, tracks: List<Track>): Boolean {
        if (generation != radioGeneration || currentEntry()?.queueId != ownerQueueId) {
            return false
        }
        val added = tracks
            .filter { it.id != currentEntry()?.track?.id }
            .map { AeriQueueEntry(UUID.randomUUID().toString(), it) }
        if (added.isEmpty()) return false
        queue.addAll(added)
        originalQueue.addAll(added)
        return true
    }

    /**
     * Removes [index]. Returns `true` if the current track was removed and a
     * new track should start playing, `false` if playback should stop or
     * continue uninterrupted.
     */
    fun removeAt(index: Int): RemoveOutcome {
        if (index !in queue.indices) return RemoveOutcome.UNCHANGED
        val removed = queue.removeAt(index)
        originalQueue.removeAll { it.queueId == removed.queueId }

        if (queue.isEmpty()) {
            queueIndex = -1
            return RemoveOutcome.STOP_PLAYBACK
        }
        if (index < queueIndex) {
            queueIndex--
            return RemoveOutcome.QUEUE_UPDATED
        }
        if (index == queueIndex) {
            if (queueIndex < queue.size) {
                return RemoveOutcome.PLAY_CURRENT
            }
            return if (repeatMode == AeriRepeat.ALL) {
                queueIndex = 0
                RemoveOutcome.PLAY_CURRENT
            } else {
                queueIndex = -1
                RemoveOutcome.STOP_PLAYBACK
            }
        }
        return RemoveOutcome.QUEUE_UPDATED
    }

    fun moveItem(fromIndex: Int, toIndex: Int): Boolean {
        if (fromIndex !in queue.indices || toIndex !in queue.indices || fromIndex == toIndex) {
            return false
        }
        val moved = queue.removeAt(fromIndex)
        queue.add(toIndex, moved)
        queueIndex = when {
            queueIndex == fromIndex -> toIndex
            fromIndex < queueIndex && toIndex >= queueIndex -> queueIndex - 1
            fromIndex > queueIndex && toIndex <= queueIndex -> queueIndex + 1
            else -> queueIndex
        }
        if (!shuffleEnabled) {
            originalQueue.clear()
            originalQueue.addAll(queue)
        }
        return true
    }

    fun clearUpcoming(): Boolean {
        if (queueIndex !in queue.indices) return false
        radioGeneration++
        if (queueIndex >= queue.lastIndex) return false
        val removedIds = queue.subList(queueIndex + 1, queue.size).map { it.queueId }.toSet()
        queue.subList(queueIndex + 1, queue.size).clear()
        originalQueue.removeAll { it.queueId in removedIds }
        return true
    }

    fun setShuffle(enabled: Boolean): Boolean {
        if (shuffleEnabled == enabled) return false
        shuffleEnabled = enabled
        val current = currentEntry() ?: return true
        if (queue.size <= 1) return true
        if (enabled) {
            val upcoming = queue.filterIndexed { i, _ -> i > queueIndex }.shuffled()
            val past = queue.take(queueIndex)
            queue.clear()
            queue.addAll(past)
            queue.add(current)
            queue.addAll(upcoming)
            queueIndex = past.size
        } else {
            queue.clear()
            queue.addAll(originalQueue)
            queueIndex = queue.indexOfFirst { it.queueId == current.queueId }.coerceAtLeast(0)
        }
        return true
    }

    fun hasNext(): Boolean {
        if (queue.isEmpty() || queueIndex < 0) return false
        if (repeatMode == AeriRepeat.ALL) return true
        return queueIndex + 1 < queue.size
    }

    fun advanceNext(): Boolean {
        if (queue.isEmpty() || queueIndex < 0) return false
        val nextIdx = queueIndex + 1
        if (nextIdx in queue.indices) {
            queueIndex = nextIdx
        } else if (repeatMode == AeriRepeat.ALL) {
            queueIndex = 0
        } else {
            return false
        }
        currentRetryCount = 0
        return true
    }

    fun movePrevious(currentPositionMs: Long): PreviousOutcome {
        if (queue.isEmpty() || queueIndex < 0) return PreviousOutcome.NO_OP
        if (currentPositionMs > 3000L) return PreviousOutcome.SEEK_START
        val prevIdx = queueIndex - 1
        if (prevIdx in queue.indices) {
            queueIndex = prevIdx
            currentRetryCount = 0
            return PreviousOutcome.PLAY_CURRENT
        }
        if (repeatMode == AeriRepeat.ALL) {
            queueIndex = queue.lastIndex
            currentRetryCount = 0
            return PreviousOutcome.PLAY_CURRENT
        }
        return PreviousOutcome.SEEK_START
    }

    fun nextRetryBackoffMs(recoverable: Boolean): Long? {
        if (!recoverable || currentRetryCount >= 2) return null
        currentRetryCount++
        return if (currentRetryCount == 1) 500L else 1500L
    }

    fun shouldSkipAfterFailure(): Boolean {
        consecutiveErrors++
        return consecutiveErrors < queue.size && hasNext()
    }

    enum class RemoveOutcome { UNCHANGED, QUEUE_UPDATED, PLAY_CURRENT, STOP_PLAYBACK }
    enum class PreviousOutcome { NO_OP, SEEK_START, PLAY_CURRENT }
}
