// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/core/sound/app_sounds.dart';
import 'package:opennutritracker/physiqueos/core/sound/physique_binding.dart';
import 'package:opennutritracker/physiqueos/features/settings/app_sounds_tile.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/exercises_editor.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_labels.dart';

import '../../memory_store.dart';
import '../../physique_app.dart';

const _channel = MethodChannel('physiqueos/sounds');

/// What reaches the phone.
class _Phone implements BinaryMessenger {
  final sent = <String>[];

  @override
  Future<ByteData?>? send(String channel, ByteData? message) {
    sent.add(channel);
    return null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late List<String> played;
  late MemoryHive hive;
  late AppSounds sounds;

  setUp(() {
    played = [];
    messenger.setMockMethodCallHandler(_channel, (call) async {
      played.add(call.method);
      return null;
    });
    hive = MemoryHive();
    locator.registerSingleton(sounds = AppSounds(hive.store));
  });

  tearDown(() async {
    messenger.setMockMethodCallHandler(_channel, null);
    await locator.reset();
  });

  group('a tap', () {
    final click = const JSONMethodCodec().encodeMethodCall(
      const MethodCall('SystemSound.play', 'SystemSoundType.click'),
    );
    late _Phone phone;
    late TapSoundMessenger app;

    setUp(() => app = TapSoundMessenger(phone = _Phone()));

    test('has our sound in place of the phone\'s', () async {
      await app.send(SystemChannels.platform.name, click);
      expect(played, ['tap']);
      expect(phone.sent, isEmpty);
    });

    // What the messenger above listens for is Flutter's to change.
    testWidgets('is still how Flutter reports a button', (tester) async {
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        calls.add(call);
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      await tester.pumpWidget(
        physiqueApp(
          Scaffold(
            body: FilledButton(onPressed: () {}, child: const Text('Tap')),
          ),
        ),
      );
      await tester.tap(find.byType(FilledButton));
      final expected = const JSONMethodCodec().decodeMethodCall(click);
      expect(
        calls.where(
          (call) =>
              call.method == expected.method &&
              call.arguments == expected.arguments,
        ),
        hasLength(1),
      );
    });

    test('has the phone\'s own again with app sounds off', () async {
      await sounds.setEnabled(false);
      app.send(SystemChannels.platform.name, click);
      expect(played, isEmpty);
      expect(phone.sent, [SystemChannels.platform.name]);
    });

    test('has the phone\'s own before the app has started', () async {
      await locator.reset();
      app.send(SystemChannels.platform.name, click);
      expect(phone.sent, [SystemChannels.platform.name]);
    });

    test('leaves every other message alone', () {
      final other = const JSONMethodCodec().encodeMethodCall(
        const MethodCall('HapticFeedback.vibrate'),
      );
      app.send(SystemChannels.platform.name, other);
      app.send('something/else', click);
      app.send(SystemChannels.platform.name, null);
      expect(phone.sent, hasLength(3));
      expect(played, isEmpty);
    });
  });

  test('the setting is kept, for every profile', () async {
    await sounds.setEnabled(false);
    hive.switchTo('other');
    final next = AppSounds(hive.store);
    expect(next.enabled.value, isTrue);
    await next.load();
    expect(next.enabled.value, isFalse);
  });

  test('a phone that cannot play is no error', () async {
    messenger.setMockMethodCallHandler(
      _channel,
      (_) async => throw PlatformException(code: 'broken'),
    );
    sounds.play(AppSound.tap);
    messenger.setMockMethodCallHandler(_channel, null);
    sounds.play(AppSound.tap);
    await pumpEventQueue();
  });

  testWidgets('Settings turns them off and on', (tester) async {
    await tester.pumpWidget(
      physiqueApp(
        Scaffold(
          body: Column(children: physiqueOSDisplayTiles(AppPalette.light)),
        ),
      ),
    );
    await tester.tapId('settings-app-sounds');
    expect(sounds.enabled.value, isFalse);
    expect(played, isEmpty);
    await tester.tapId('settings-app-sounds');
    expect(sounds.enabled.value, isTrue);
    expect(played, ['setDone']);
  });

  testWidgets('are offered on Android only', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final tiles = physiqueOSDisplayTiles(AppPalette.light);
    sounds.play(AppSound.tap);
    debugDefaultTargetPlatformOverride = null;
    expect(tiles, isEmpty);
    expect(played, isEmpty);
  });

  testWidgets('ticking a set is heard, taking the tick back is not', (
    tester,
  ) async {
    await tester.pumpWidget(
      physiqueApp(
        Scaffold(
          body: SingleChildScrollView(
            child: ExercisesEditor(
              initial: [
                SessionExercise(builtInExercises.first, const [WorkoutSet()]),
              ],
              unit: LiftUnit.kg,
              canTick: true,
              onChanged: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    expect(played, ['setDone']);
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    expect(played, ['setDone']);
  });

  test('Android knows every sound, and its file is there', () {
    final kotlin = File(
      'android/app/src/main/kotlin/com/opennutritracker/ont/opennutritracker/'
      'PhysiqueSounds.kt',
    ).readAsStringSync();
    for (final sound in AppSound.values) {
      final file = RegExp(
        '"${sound.name}" to pool\\.load\\(context, R\\.raw\\.(\\w+)',
      ).firstMatch(kotlin)?.group(1);
      expect(
        File('android/app/src/main/res/raw/$file.wav').existsSync(),
        isTrue,
        reason: sound.name,
      );
    }
  });
}
