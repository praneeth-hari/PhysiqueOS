// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/features/music/data/aeri_library_repository.dart';
import 'package:opennutritracker/physiqueos/features/music/data/aeri_music.dart';
import 'package:opennutritracker/physiqueos/features/music/data/phone_music.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/aeri_player.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/music_player.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/song.dart';
import 'package:opennutritracker/physiqueos/features/music/presentation/aeri_card.dart';
import 'package:opennutritracker/physiqueos/features/music/presentation/music_bar.dart';
import 'package:opennutritracker/physiqueos/features/music/presentation/music_labels.dart';
import 'package:opennutritracker/physiqueos/features/music/presentation/music_screen.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

import '../../memory_store.dart';
import '../../physique_app.dart';

final _l10n = physiqueStringsFor(const Locale('en'));

const testSongs = [
  Song(1, 'First set', artist: 'The Lifters', duration: Duration(seconds: 178)),
  Song(6, 'Heavy day', artist: 'Iron Row', duration: Duration(seconds: 220)),
  Song(8, 'One more rep', duration: Duration(seconds: 245)),
];

/// A phone with songs, which plays them without a sound.
class FakePhoneMusic implements PhoneMusic {
  bool isGranted;
  bool grants;
  List<Song> found;
  final done = <String>[];
  Playback? playback;
  void Function(Playback?)? _onChange;
  List<Song> queue = const [];

  FakePhoneMusic({
    this.isGranted = true,
    this.grants = true,
    this.found = testSongs,
  });

  void tell({
    int? index,
    bool? isPlaying,
    Duration position = Duration.zero,
    bool? shuffle,
    RepeatSongs? repeat,
    bool failed = false,
  }) {
    final place = index ?? playback!.index;
    playback = Playback(
      songId: queue[place].id,
      index: place,
      count: queue.length,
      isPlaying: isPlaying ?? playback!.isPlaying,
      shuffle: shuffle ?? playback?.shuffle ?? false,
      repeat: repeat ?? playback?.repeat ?? RepeatSongs.off,
      failed: failed,
      position: position,
      at: DateTime.now(),
    );
    _onChange?.call(playback);
  }

  @override
  Future<bool> isAllowed() async => isGranted;

  @override
  Future<bool> askToAllow() async => isGranted = grants;

  @override
  Future<void> openSettings() async => done.add('settings');

  @override
  Future<List<Song>> songs() async => found;

  @override
  Future<void> listen(void Function(Playback?) onChange) async {
    _onChange = onChange;
    onChange(playback);
  }

  @override
  Future<void> play(List<Song> songs, int index) async {
    queue = songs;
    tell(index: index, isPlaying: true);
  }

  @override
  Future<void> toggle() async => tell(isPlaying: !playback!.isPlaying);

  @override
  Future<void> next() async => tell(index: playback!.index + 1);

  @override
  Future<void> previous() async => tell(index: playback!.index - 1);

  @override
  Future<void> seek(Duration position) async => tell(position: position);

  @override
  Future<void> shuffle(bool on) async => tell(shuffle: on);

  @override
  Future<void> repeat(RepeatSongs repeat) async => tell(repeat: repeat);

  double volume = 1.0;

  @override
  Future<double> getVolume() async => volume;

  @override
  Future<void> setVolume(double value) async {
    volume = value;
    done.add('volume:$value');
  }
}

/// A fake Aeri YouTube Music client for testing.
class FakeAeriMusic implements AeriMusic {
  AeriPlayback? playback;
  final done = <String>[];
  AeriEventSink? _sink;
  String? cookie;

  FakeAeriMusic([this.playback]);

  void tell(AeriPlayback now) {
    playback = now;
    _sink?.onMetadata(now.track);
    _sink?.onQueue(
      now.queue,
      now.originalQueue,
      now.currentQueueId,
      now.queueIndex,
    );
    _sink?.onPlayback(now);
  }

  @override
  Future<AeriPlayback?> connect(AeriEventSink sink) async {
    _sink = sink;
    return playback;
  }

  @override
  Future<AeriHomeData> home({String params = ''}) async => const AeriHomeData(
    chips: [AeriChip(title: 'Workout', params: 'workout')],
    shelves: [
      AeriShelf(
        title: 'Quick picks',
        tracks: [AeriTrack(id: 'v1', title: 'Leg day mix', artist: 'Somebody')],
      ),
    ],
  );

  @override
  Future<List<AeriShelf>> search(String query, {String filter = ''}) async =>
      const [];

  @override
  Future<AeriBrowseData> browse(String browseId) async =>
      const AeriBrowseData(title: 'Playlist');

  @override
  Future<AeriLyricsData> lyrics(AeriTrack track) async =>
      const AeriLyricsData();

  @override
  Future<void> playTrack(AeriTrack track, {List<AeriTrack>? queue}) async =>
      done.add('playTrack:${track.id}');

  @override
  Future<void> playNext(AeriTrack track) async =>
      done.add('playNext:${track.id}');

  @override
  Future<void> addToQueue(AeriTrack track) async =>
      done.add('addToQueue:${track.id}');

  @override
  Future<void> removeAt(int index) async => done.add('removeAt:$index');

  @override
  Future<void> moveItem(int fromIndex, int toIndex) async =>
      done.add('move:$fromIndex->$toIndex');

  @override
  Future<void> jumpTo(int index) async => done.add('jumpTo:$index');

  @override
  Future<void> clearUpcoming() async => done.add('clearUpcoming');

  @override
  Future<void> restoreQueue(
    List<AeriQueueItem> entries, {
    List<AeriQueueItem> originalEntries = const [],
    String? currentQueueId,
    required int index,
    required bool shuffle,
    required AeriRepeatMode repeat,
  }) async => done.add('restore:${entries.length}');

  @override
  Future<void> setShuffle(bool enabled) async => done.add('shuffle:$enabled');

  @override
  Future<void> setRepeat(AeriRepeatMode mode) async =>
      done.add('repeat:${mode.name}');

  double volume = 1.0;

  @override
  Future<double> getVolume() async => volume;

  @override
  Future<void> setVolume(double value) async {
    volume = value;
    done.add('volume:$value');
  }

  @override
  Future<void> play() async => done.add('play');

  @override
  Future<void> pause() async => done.add('pause');

  @override
  Future<void> toggle() async => done.add('toggle');

  @override
  Future<void> next() async => done.add('next');

  @override
  Future<void> previous() async => done.add('previous');

  @override
  Future<void> seekTo(int positionMs) async => done.add('seek:$positionMs');

  @override
  Future<String?> getCookie() async => cookie;

  @override
  Future<void> setCookie(String value) async {
    cookie = value;
    done.add('cookie:$value');
  }

  @override
  Future<bool> signIn() async {
    cookie = 'SAPISID=test';
    done.add('signIn');
    return true;
  }

  @override
  Future<void> signOut() async {
    cookie = null;
    done.add('signOut');
  }
}

const _playing = AeriPlayback(
  available: true,
  track: AeriTrack(id: 'v1', title: 'Leg day mix', artist: 'Somebody'),
  isPlaying: true,
);

void main() {
  late MemoryHive hive;
  late PhysiqueStore store;
  late FakePhoneMusic phone;
  late MusicPlayer player;

  void use(FakePhoneMusic music) {
    phone = music;
    player = MusicPlayer(phone, store);
  }

  setUp(() {
    hive = MemoryHive();
    store = hive.store;
    use(FakePhoneMusic());
  });

  group('Aeri YouTube Music', () {
    Future<void> show(WidgetTester tester, Widget body) async {
      await tester.pumpWidget(physiqueApp(Scaffold(body: body)));
      await tester.pumpAndSettle();
    }

    testWidgets('hides the card when native library is unavailable', (
      tester,
    ) async {
      final app = FakeAeriMusic(const AeriPlayback(available: false));
      await show(tester, AeriCard(AeriPlayer(app)));
      expect(find.bySemanticsIdentifier('aeri-browse'), findsNothing);
      expect(find.bySemanticsIdentifier('aeri-play'), findsNothing);
    });

    test('understands what Android says of Aeri state', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      const channel = MethodChannel('physiqueos/aeri-music');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      Object? answer;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'getCookie') return null;
        return answer;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final sink = AeriEventSink(
        onMetadata: (_) {},
        onQueue: (_, _, _, _) {},
        onPlayback: (_) {},
        onPosition: (_, _) {},
        onError: (_) {},
      );
      answer = {'available': false};
      final off = await const ChannelAeriMusic().connect(sink);
      answer = {
        'available': true,
        'metadata': {
          'track': {'id': 'abc', 'title': 'Pump It', 'artist': 'BEP'},
        },
        'queue': {'queue': const <Object>[], 'queueIndex': -1},
        'playback': {'available': true, 'isPlaying': true, 'repeat': 'all'},
      };
      final on = await const ChannelAeriMusic().connect(sink);
      expect(off!.available, false);
      expect(on!.available, true);
      expect(on.track?.title, 'Pump It');
      expect(on.repeat, AeriRepeatMode.all);
    });

    test(
      'persists liked songs, playlists, history, and search terms',
      () async {
        final repo = AeriLibraryRepository(store);
        final aeri = AeriPlayer(FakeAeriMusic(), library: repo);
        await aeri.load();

        const t1 = AeriTrack(id: 's1', title: 'Warmup Beat', artist: 'DJ');
        const t2 = AeriTrack(id: 's2', title: 'PR Anthem', artist: 'Rock');
        await aeri.toggleLike(t1);
        expect(aeri.isLiked('s1'), true);
        await aeri.toggleLike(t1);
        expect(aeri.isLiked('s1'), false);

        final pl = await aeri.createPlaylist('Push Day', initialTracks: [t1]);
        expect(pl, isNotNull);
        await aeri.addTrackToPlaylist(pl!.id, t2);
        expect(aeri.playlists.single.tracks.length, 2);
        await aeri.reorderPlaylist(pl.id, 0, 1);
        expect(aeri.playlists.single.tracks.first.id, 's2');
        await aeri.removeTrackFromPlaylist(pl.id, 0);
        expect(aeri.playlists.single.tracks.length, 1);

        await aeri.setWorkoutPreset(
          WorkoutMusicPreset(
            targetId: 'Push Day',
            sourceType: 'playlist',
            playlistId: pl.id,
            label: 'Push Day',
          ),
        );
        expect(
          aeri.presetForWorkout(null, 'Push Day + Triceps')?.playlistId,
          pl.id,
        );
      },
    );

    test('forwards queue, shuffle, repeat, and source coordination', () async {
      var pausedLocal = false;
      final fake = FakeAeriMusic(_playing);
      final aeri = AeriPlayer(fake, onStartPlaying: () => pausedLocal = true);
      await aeri.load();

      const t2 = AeriTrack(id: 'v2', title: 'Second', artist: 'A');
      await aeri.playNext(t2);
      await aeri.addToQueue(t2);
      await aeri.moveQueueItem(1, 2);
      await aeri.removeFromQueue(1);
      await aeri.clearUpcomingQueue();
      await aeri.toggleShuffle();
      await aeri.cycleRepeat();
      aeri.play();

      expect(pausedLocal, true);
      expect(fake.done, [
        'playNext:v2',
        'addToQueue:v2',
        'move:1->2',
        'removeAt:1',
        'clearUpcoming',
        'shuffle:true',
        'repeat:all',
        'play',
      ]);
    });

    test(
      'supports backward-compatible queue snapshots & original shuffle order',
      () {
        final legacy = AeriQueueSnapshot.fromJson({
          'entries': [
            {'queueId': 'q1', 'id': 't1', 'title': 'One'},
            {'queueId': 'q2', 'id': 't2', 'title': 'Two'},
          ],
          'index': 1,
          'shuffle': true,
          'repeat': 'all',
        });
        expect(legacy.entries.length, 2);
        expect(legacy.originalEntries.length, 2);
        expect(legacy.currentQueueId, isNull);

        final modern = AeriQueueSnapshot.fromJson({
          'entries': [
            {'queueId': 'q2', 'id': 't2', 'title': 'Two'},
            {'queueId': 'q1', 'id': 't1', 'title': 'One'},
          ],
          'originalEntries': [
            {'queueId': 'q1', 'id': 't1', 'title': 'One'},
            {'queueId': 'q2', 'id': 't2', 'title': 'Two'},
          ],
          'currentQueueId': 'q2',
          'index': 0,
          'shuffle': true,
          'repeat': 'off',
        });
        expect(modern.originalEntries.first.queueId, 'q1');
        expect(modern.currentQueueId, 'q2');
      },
    );

    test('preserves user volume across overlapping rest-timer ducks', () async {
      final fake = FakeAeriMusic(_playing)..volume = 0.8;
      final aeri = AeriPlayer(fake);
      await aeri.load();

      await aeri.duckVolume(
        factor: 0.25,
        duration: const Duration(milliseconds: 40),
      );
      expect(fake.volume, closeTo(0.2, 0.001));
      await aeri.duckVolume(
        factor: 0.25,
        duration: const Duration(milliseconds: 40),
      );
      expect(fake.volume, closeTo(0.2, 0.001));
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(fake.volume, closeTo(0.8, 0.001));
    });

    testWidgets('shows browse button when idle, then playback controls', (
      tester,
    ) async {
      final app = FakeAeriMusic(const AeriPlayback(available: true));
      await show(tester, AeriCard(AeriPlayer(app)));
      expect(find.bySemanticsIdentifier('aeri-browse'), findsOneWidget);

      app.tell(_playing);
      await tester.pumpAndSettle();
      expect(find.text('Leg day mix'), findsOneWidget);
      for (final id in ['aeri-previous', 'aeri-play', 'aeri-next']) {
        await tester.tapId(id);
      }
      expect(app.done, ['previous', 'toggle', 'next']);
    });

    testWidgets('takes the workout bar while it plays', (tester) async {
      final app = FakeAeriMusic(_playing);
      await show(tester, MusicBar(player, aeri: AeriPlayer(app)));
      expect(find.text('Leg day mix'), findsOneWidget);
      await tester.tapId('music-bar-play');
      await tester.tapId('music-bar-next');
      expect(app.done, ['toggle', 'next']);
      expect(phone.playback, isNull);
    });

    testWidgets('gives the bar back to a song of ours', (tester) async {
      await player.load();
      player.play(testSongs);
      final app = FakeAeriMusic(
        const AeriPlayback(
          available: true,
          track: AeriTrack(id: 'v2', title: 'Paused there'),
        ),
      );
      await show(tester, MusicBar(player, aeri: AeriPlayer(app)));
      expect(find.text('First set'), findsOneWidget);
    });
  });

  group('the player', () {
    test('keeps playlists in their order, for this profile', () async {
      await player.load();
      await player.setInPlaylist(Playlist.gym, testSongs[2], true);
      await player.setInPlaylist(Playlist.gym, testSongs[0], true);
      await player.setInPlaylist(Playlist.warmUp, testSongs[1], true);

      // As after a restart, with one song gone from the phone.
      use(FakePhoneMusic(found: testSongs.sublist(0, 2)));
      await player.load();
      expect(player.songsOf(Playlist.gym).map((s) => s.id), [1]);
      expect(player.songsOf(Playlist.warmUp).map((s) => s.id), [6]);
      expect(player.songsOf(null), hasLength(2));

      hive.switchTo('other');
      await player.reloadPlaylists();
      expect(player.songsOf(Playlist.gym), isEmpty);
    });

    test('takes a song out again', () async {
      await player.load();
      await player.setInPlaylist(Playlist.gym, testSongs[0], true);
      await player.setInPlaylist(Playlist.gym, testSongs[0], true);
      expect(player.songsOf(Playlist.gym), hasLength(1));
      await player.setInPlaylist(Playlist.gym, testSongs[0], false);
      expect(player.songsOf(Playlist.gym), isEmpty);
    });

    test('never asks on its own', () async {
      use(FakePhoneMusic(isGranted: false, grants: false));
      await player.load();
      expect(player.access, MusicAccess.notAsked);
      await player.load(ask: true);
      expect(player.access, MusicAccess.refused);
      await player.load();
      expect(player.access, MusicAccess.refused);
      phone.isGranted = true;
      await player.load();
      expect(player.access, MusicAccess.allowed);
    });

    test('counts on between two reports', () {
      final at = DateTime(2026, 12, 23, 18);
      Playback playback(bool isPlaying) => Playback(
        songId: 1,
        index: 0,
        count: 1,
        isPlaying: isPlaying,
        position: const Duration(seconds: 10),
        at: at,
      );
      final later = at.add(const Duration(seconds: 5));
      expect(playback(true).positionAt(later), const Duration(seconds: 15));
      expect(playback(false).positionAt(later), const Duration(seconds: 10));
    });
  });

  test('a song is found by title and artist', () {
    expect(testSongs[1].matches('iron HEAVY'), isTrue);
    expect(testSongs[1].matches('iron light'), isFalse);
    expect(formatLength(testSongs[2].duration), '4:05');
  });

  group('the channel', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel('physiqueos/music');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    test('reads what Android sends, and sends what it needs', () async {
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return switch (call.method) {
          'songs' => [
            {
              'id': 5,
              'title': 'A',
              'artist': null,
              'duration': 1500,
              'album': 2,
            },
          ],
          _ => null,
        };
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      const music = ChannelPhoneMusic();
      final song = (await music.songs()).single;
      expect(song.duration, const Duration(milliseconds: 1500));

      final heard = <Playback?>[];
      await music.listen(heard.add);
      await messenger.handlePlatformMessage(
        channel.name,
        channel.codec.encodeMethodCall(
          const MethodCall('state', {
            'id': 5,
            'index': 0,
            'count': 1,
            'isPlaying': true,
            'position': 700,
            'shuffle': true,
            'repeat': 'one',
            'failed': false,
          }),
        ),
        (_) {},
      );
      expect(heard.first, isNull);
      expect(heard.last!.songId, 5);
      expect(heard.last!.repeat, RepeatSongs.one);

      await music.play([song], 0);
      expect(calls.last.arguments, {
        'songs': [
          {'id': 5, 'title': 'A', 'artist': null, 'album': 2},
        ],
        'index': 0,
      });
    });

    // The names are typed by hand on both sides.
    test('has the methods Kotlin answers', () {
      final kotlin = File(
        'android/app/src/main/kotlin/com/opennutritracker/ont/'
        'opennutritracker/PhysiqueMusic.kt',
      ).readAsStringSync();
      final dart = File(
        'lib/physiqueos/features/music/data/phone_music.dart',
      ).readAsStringSync();
      final methods = RegExp(
        r"_channel\s*\.?\s*\.?invoke\w*(?:<.*>)?\(\s*'(\w+)'",
      ).allMatches(dart).map((m) => m[1]!).toSet();
      expect(methods, hasLength(11));
      for (final method in methods) {
        expect(kotlin, contains('"$method"'));
      }
    });
  });

  group('the screen', () {
    Future<void> show(
      WidgetTester tester, {
      Size size = const Size(400, 1400),
      double textScale = 1,
    }) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        physiqueApp(MusicScreen(player), textScale: textScale),
      );
      await settleStorage(tester);
    }

    testWidgets('asks before it reads the songs', (tester) async {
      use(FakePhoneMusic(isGranted: false));
      await show(tester);
      expect(find.text(_l10n.musicWelcomeHelp), findsOneWidget);
      await tester.tapId('music-allow');
      expect(find.text(_l10n.musicEmpty), findsOneWidget);
    });

    testWidgets('leads to the settings when refused', (tester) async {
      use(FakePhoneMusic(isGranted: false, grants: false));
      await show(tester);
      await tester.tapId('music-allow');
      await tester.tapId('music-settings');
      expect(phone.done, ['settings']);
    });

    testWidgets('says so when the phone has no songs', (tester) async {
      use(FakePhoneMusic(found: const []));
      await show(tester);
      expect(find.text(_l10n.musicNone), findsOneWidget);
    });

    testWidgets('fills the gym playlist, and plays it', (tester) async {
      await show(tester);
      await tester.tapId('music-add');
      await tester.enterId('playlist-search', 'heavy');
      expect(find.byType(CheckboxListTile), findsOneWidget);
      await tester.tapId('playlist-song-6');
      await tester.enterId('playlist-search', '');
      await tester.tapId('playlist-song-8');
      await tester.pageBack();
      await settleStorage(tester);

      expect(find.text(_l10n.musicSongs(2)), findsOneWidget);
      await tester.tapId('music-play');
      expect(phone.queue.map((s) => s.id), [6, 8]);
      expect(find.textContaining(_l10n.musicPlace(1, 2)), findsOneWidget);
      await tester.tapId('music-next');
      expect(player.current!.id, 8);
      await tester.tapId('music-previous');
      await tester.tapId('music-shuffle');
      expect(player.playback!.shuffle, isTrue);
      await tester.tapId('music-repeat');
      await tester.tapId('music-repeat');
      expect(player.playback!.repeat, RepeatSongs.one);
      await tester.tapId('music-repeat');
      expect(player.playback!.repeat, RepeatSongs.off);
      await tester.tapId('music-play');
      expect(player.playback!.isPlaying, isFalse);
    });

    testWidgets('plays a song that is tapped, from where the user slides', (
      tester,
    ) async {
      await show(tester);
      await tester.tap(find.text(_l10n.musicAll));
      await tester.pumpAndSettle();
      await tester.tapId('music-song-6');
      expect(phone.queue, hasLength(3));
      expect(player.current!.id, 6);
      await tester.tapId('music-play');

      await tester.tapAt(tester.getCenter(find.byType(Slider)));
      await tester.pumpAndSettle();
      expect(player.playback!.position.inSeconds, closeTo(110, 2));
      expect(find.text('3:40'), findsWidgets);
    });

    testWidgets('tells once that a song does not play', (tester) async {
      await show(tester);
      await player.load();
      player.play(testSongs);
      phone
        ..tell(failed: true, isPlaying: false)
        ..tell(failed: true, isPlaying: false);
      await tester.pump();
      expect(find.text(_l10n.musicFailed), findsOneWidget);
    });

    testWidgets('fits a small phone at twice the text size', (tester) async {
      await show(tester, size: const Size(320, 640), textScale: 2);
      player.play(testSongs, 1);
      await tester.pump();
      expect(tester.takeException(), isNull);
      player.toggle();
      await tester.pump();
    });
  });

  testWidgets('the bar plays the gym playlist, then shows the song', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await player.load();
      await player.setInPlaylist(Playlist.gym, testSongs[1], true);
      await player.setInPlaylist(Playlist.gym, testSongs[0], true);
    });
    await tester.pumpWidget(physiqueApp(Scaffold(body: MusicBar(player))));
    await settleStorage(tester);
    expect(find.text(_l10n.musicGym), findsOneWidget);
    expect(find.bySemanticsIdentifier('music-bar-next'), findsNothing);
    await tester.tapId('music-bar-play');
    expect(find.text('Heavy day'), findsOneWidget);
    await tester.tapId('music-bar-next');
    expect(find.text('First set'), findsOneWidget);
    await tester.tapId('music-bar-play');
    expect(player.playback!.isPlaying, isFalse);
  });
}
