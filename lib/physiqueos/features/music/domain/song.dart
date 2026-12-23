// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

/// A song on the phone, by Android's own number for it.
class Song {
  final int id;
  final String title;
  final String? artist;
  final Duration duration;

  /// Android's number for the album, for its cover on the lock screen.
  final int? album;

  const Song(
    this.id,
    this.title, {
    this.artist,
    this.duration = Duration.zero,
    this.album,
  });

  bool matches(String query) {
    final text = '$title ${artist ?? ''}'.toLowerCase();
    return query.toLowerCase().split(' ').every(text.contains);
  }
}

/// The user's playlists. Their names are stored.
enum Playlist { gym, warmUp }

enum RepeatSongs { off, all, one }

/// What the player does, as of [at].
class Playback {
  final int songId;

  /// Its place in what was started, from 0, and how many that is.
  final int index;
  final int count;
  final bool isPlaying;
  final bool shuffle;
  final RepeatSongs repeat;

  /// The song, and those after it, could not be played.
  final bool failed;

  /// Where the song was at [at].
  final Duration position;
  final DateTime at;

  const Playback({
    required this.songId,
    required this.index,
    required this.count,
    required this.isPlaying,
    this.shuffle = false,
    this.repeat = RepeatSongs.off,
    this.failed = false,
    required this.position,
    required this.at,
  });

  /// Where the song is now. The player only tells when something changes.
  Duration positionAt(DateTime now) =>
      isPlaying ? position + now.difference(at) : position;
}
