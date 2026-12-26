// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/features/music/data/youtube_library.dart';
import 'package:opennutritracker/physiqueos/features/music/data/youtube_share.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/youtube_station.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/youtube_video.dart';
import 'package:opennutritracker/physiqueos/features/music/presentation/youtube_panel.dart';
import 'package:opennutritracker/physiqueos/features/music/presentation/youtube_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_labels.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/live_workout.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

import '../../memory_store.dart';
import '../../physique_app.dart';

final _l10n = physiqueStringsFor(const Locale('en'));

class _Controls implements YouTubeControls {
  final done = <String>[];

  @override
  Future<void> load(YouTubeVideo video, {required bool play}) async =>
      done.add('${play ? 'play' : 'show'} ${video.id}');

  @override
  Future<void> play() async => done.add('play');

  @override
  Future<void> pause() async => done.add('pause');

  @override
  Future<void> next() async => done.add('next');

  @override
  Future<void> previous() async => done.add('previous');
}

/// A YouTube that knows every video by its id, except "missing".
http.Client _youtube() => MockClient((request) async {
  expect(request.url.host, 'www.youtube.com');
  expect(request.url.path, '/oembed');
  final link = Uri.parse(request.url.queryParameters['url']!);
  final id = link.queryParameters['v'] ?? link.queryParameters['list'];
  return id == 'missing'
      ? http.Response('Not Found', 404)
      : http.Response('{"title":"Name of $id","author_name":"Someone"}', 200);
});

YouTubeStation _station([http.Client? client]) => YouTubeStation(
  YouTubeLibrary(MemoryHive().store, client: client ?? _youtube()),
);

void main() {
  test('finds the video in the links YouTube gives out', () {
    for (final link in [
      'https://www.youtube.com/watch?v=dQw4w9WgXcQ&list=RD1',
      'https://m.youtube.com/watch?app=desktop&v=dQw4w9WgXcQ',
      'https://music.youtube.com/watch?v=dQw4w9WgXcQ&si=abc',
      'Listen to this: https://youtu.be/dQw4w9WgXcQ?si=abc now',
      'https://youtube.com/shorts/dQw4w9WgXcQ',
      'https://www.youtube.com/live/dQw4w9WgXcQ?feature=share',
    ]) {
      final video = YouTubeVideo.parse(link)!;
      expect(video.id, 'dQw4w9WgXcQ', reason: link);
      expect(video.isList, isFalse, reason: link);
    }
    final list = YouTubeVideo.parse(
      'https://music.youtube.com/playlist?list=PLabc_-123',
    )!;
    expect((list.id, list.isList), ('PLabc_-123', true));
  });

  test('finds none in anything else', () {
    for (final text in [
      '',
      'leg day songs',
      'https://m.youtube.com/results?search_query=gym',
      'https://notyoutube.com/watch?v=dQw4w9WgXcQ',
      'https://youtube.com.example.com/watch?v=dQw4w9WgXcQ',
      "https://youtu.be/a');alert('",
    ]) {
      expect(YouTubeVideo.parse(text), isNull, reason: text);
    }
  });

  test('keeps a video under its name, and not one that is missing', () async {
    final station = _station();
    await station.add(const YouTubeVideo('first'));
    await station.add(const YouTubeVideo('PLsecond', isList: true));
    await expectLater(
      station.add(const YouTubeVideo('missing')),
      throwsA(isA<YouTubeNotFound>()),
    );
    expect(station.videos!.map((video) => video.title), [
      'Name of first',
      'Name of PLsecond',
    ]);
    expect(station.videos!.map((video) => video.isList), [false, true]);

    await station.remove(station.videos!.first);
    expect(station.videos!.single.id, 'PLsecond');
  });

  test('keeps a video without its name when there is no network', () async {
    final station = _station(
      MockClient((_) async => throw http.ClientException('offline')),
    );
    expect((await station.add(const YouTubeVideo('first'))).title, isNull);
    expect(station.videos, hasLength(1));
  });

  test('plays one video after the other, and leaves playlists alone', () async {
    final station = _station();
    await station.add(const YouTubeVideo('first'));
    await station.add(const YouTubeVideo('second'));
    await station.add(const YouTubeVideo('PLthird', isList: true));
    final player = _Controls();
    station
      ..attach(player)
      ..toggle();
    expect(station.isPlaying, isTrue);
    station
      ..onState(1)
      ..toggle()
      ..onState(2)
      ..toggle()
      ..onState(1)
      ..onState(0);
    expect(station.current!.id, 'second');
    station
      ..next()
      ..onState(0)
      ..next()
      ..previous();
    expect(player.done, [
      'play first',
      'pause',
      'play',
      'play second',
      'play PLthird',
      'next',
      'previous',
    ]);
  });

  test('a new panel shows the video, and does not start it', () async {
    final station = _station();
    final video = await station.add(const YouTubeVideo('first'));
    final before = _Controls();
    station
      ..attach(before)
      ..play(video)
      ..onState(1)
      ..detach(before);
    final after = _Controls();
    station
      ..attach(after)
      ..detach(before)
      ..pause();
    expect(after.done, ['show first', 'pause']);
  });

  test('says why a video does not play, until another does', () async {
    final station = _station();
    final video = await station.add(const YouTubeVideo('first'));
    station
      ..play(video)
      ..onProblem(150);
    expect(station.problem, YouTubeProblem.notAllowed);
    expect(station.isPlaying, isFalse);
    station.onState(1);
    expect(station.problem, isNull);
  });

  test('takes what is shared, and answers', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel('physiqueos/youtube-share');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    String? shared = 'https://youtu.be/first';
    final told = <Object?>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'tell') told.add(call.arguments);
      return call.method == 'take' ? shared : null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final station = _station();
    final share = YouTubeShare(station, () => _l10n);
    await share.start();
    shared = 'just words';
    await share.start();
    shared = null;
    await share.start();
    expect(told, [_l10n.youtubeAdded('Name of first'), _l10n.youtubeNoLink]);
    expect(station.videos, hasLength(1));
  });

  testWidgets('a pasted link lands in the list, and plays when tapped', (
    tester,
  ) async {
    tester.platformDispatcher.views.first.physicalSize = const Size(1080, 1920);
    addTearDown(tester.platformDispatcher.views.first.reset);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform_views,
      (call) async => call.method == 'create' ? 1 : null,
    );
    final sent = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        sent.add(call.method);
        return call.method == 'Clipboard.getData'
            ? {'text': 'https://youtu.be/first'}
            : null;
      },
    );
    final station = _station();
    await tester.pumpWidget(physiqueApp(YouTubeScreen(station)));
    await settleStorage(tester);
    expect(find.text(_l10n.youtubeEmpty), findsOneWidget);

    await tester.tapId('youtube-paste');
    expect(find.text('Name of first'), findsOneWidget);
    await tester.tapId('youtube-video-1');
    expect(station.current!.id, 'first');

    station.onProblem(101);
    await tester.pumpAndSettle();
    expect(find.text(_l10n.youtubeNotAllowed), findsOneWidget);
    expect(find.bySemanticsIdentifier('youtube-video-outside'), findsOneWidget);

    await tester.tapId('youtube-video-remove-1');
    expect(find.text('Name of first'), findsNothing);
    expect(station.current, isNull);
  });

  testWidgets('a workout shows the player when asked to', (tester) async {
    YouTubeStation.isShown = true;
    addTearDown(() => YouTubeStation.isShown = false);
    tester.view
      ..physicalSize = const Size(720, 1600)
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform_views,
      (call) async => call.method == 'create' ? 1 : null,
    );
    final station = _station();
    await station.add(const YouTubeVideo('first'));
    locator.registerSingleton(station);
    addTearDown(locator.reset);
    await tester.pumpWidget(
      physiqueApp(
        Scaffold(
          body: LiveWorkout(
            initial: const [],
            unit: LiftUnit.kg,
            last: const {},
            onChanged: (_) {},
            onFinish: () {},
          ),
        ),
      ),
    );
    expect(find.byType(YouTubePanel), findsNothing);
    station.isInWorkout = true;
    await tester.pumpAndSettle();
    expect(find.byType(YouTubePanel), findsOneWidget);
    expect(tester.getSize(find.byType(AndroidView)).height, greaterThan(199));

    // From the list, which covers the workout and has no player of its own.
    await tester.tapId('youtube-video-choose');
    expect(find.byType(YouTubePanel), findsNothing);
    await tester.tapId('youtube-video-1');
    expect(find.byType(YouTubePanel), findsOneWidget);
    expect(find.text('Name of first'), findsOneWidget);
  });
}
