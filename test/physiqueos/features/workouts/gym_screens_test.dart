// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/domain/usecase/get_profiles_usecase.dart';
import 'package:opennutritracker/core/domain/entity/body_weight_unit_entity.dart';
import 'package:opennutritracker/core/utils/hive_db_provider.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/core/sound/app_sounds.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/features/home/physiqueos_today_cards.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_profile.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout_activity_linker.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/edit_session_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/exercise_history_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/exercise_picker.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/gym_page.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/record_widgets.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/muscle_map.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/records_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/routine_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/session_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_screen.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

import '../../../helpers/hive_test_setup.dart';
import '../../physique_app.dart';
import '../targets/goal_harness.dart';
import 'week_screens_test.dart' show NoProfiles;
import 'workout_activity_linker_test.dart' show linkerFor;
import 'workout_test.dart' show bench, done, pullUp, session;

final _l10n = physiqueStringsFor(const Locale('en'));

void main() {
  late GoalHarness h;
  late WorkoutRepository workouts;

  setUpAll(registerHiveAdaptersOnce);

  Future<void> show(
    WidgetTester tester, {
    Future<void> Function()? arrange,
    Widget home = const Scaffold(body: GymPage()),
    Locale locale = const Locale('en'),
    double textScale = 1,
    Size size = const Size(420, 1600),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      h = await GoalHarness.create(physiqueOS: true);
      await h.targets.recordCutOverDay(noLaterThan: DateTime(2026, 10));
      h.registerForScreens();
      workouts = WorkoutRepository(h.store);
      locator
        ..registerSingleton<GetProfilesUsecase>(NoProfiles())
        ..registerSingleton<HiveDBProvider>(h.db)
        ..registerSingleton<PhysiqueStore>(h.store)
        ..registerSingleton(workouts)
        ..registerSingleton(linkerFor(h, workouts));
      await arrange?.call();
    });
    addTearDown(() => tester.runAsync(h.dispose));
    await tester.pumpWidget(
      physiqueApp(home, locale: locale, textScale: textScale),
    );
    await settleStorage(tester);
  }

  Future<List<WorkoutSession>> sessions(WidgetTester tester) async =>
      (await tester.runAsync(workouts.getSessions))!;

  testWidgets('an empty workout, from start to history', (tester) async {
    final played = <String>[];
    const channel = MethodChannel('physiqueos/sounds');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      played.add(call.method);
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    await show(
      tester,
      arrange: () async =>
          locator.registerSingleton<AppSounds>(AppSounds(h.store)),
    );
    expect(find.text(_l10n.gymHistoryEmpty), findsOneWidget);
    await tester.tapId('gym-start-empty');

    await tester.tapId('workout-add-exercise');
    await tester.enterText(find.byType(TextField), 'bench p');
    await tester.pumpAndSettle();
    await tester.tapId('exercise-bench-press');

    await tester.tapId('workout-finish');
    expect(find.text(_l10n.gymNothingDone), findsOneWidget);

    await tester.enterId('workout-weight-1-1', '62,5');
    await tester.enterId('workout-count-1-1', '8');
    await tester.tap(find.byType(Checkbox).first);
    await settleStorage(tester);

    // Stored as it goes, so closing the app loses nothing.
    final [running] = await sessions(tester);
    expect(running.isFinished, isFalse);
    expect(running.exercises.single.sets.first.toJson(), {
      'weightKg': 62.5,
      'count': 8,
      'isDone': true,
    });

    await tester.tapId('workout-finish');
    await tester.enterId('workout-finish-minutes', '45');
    await tester.tapId('workout-finish-save');
    expect(find.byType(SessionScreen), findsOneWidget);
    expect(find.text(_l10n.gymLinked), findsOneWidget);
    expect(played, ['setDone', 'workoutDone']);

    final [finished] = await sessions(tester);
    expect(finished.minutes, 45);
    expect(finished.countingSets, 1);
    expect(finished.exercises.single.sets, hasLength(1));
    expect(h.onlyActivity.burnedKcal, 6 * 80 * 0.75);

    await tester.pageBack();
    await settleStorage(tester);
    expect(find.bySemanticsIdentifier('gym-session-1'), findsOneWidget);
    expect(find.bySemanticsIdentifier('gym-start-empty'), findsOneWidget);
  });

  testWidgets('a workout not to be counted stays out of the diary', (
    tester,
  ) async {
    await show(
      tester,
      arrange: () => workouts.saveSession(
        session('a', {
          bench: [done(60, 8)],
        }, minutes: null),
      ),
    );
    await tester.tapId('gym-resume');
    await tester.tapId('workout-finish');
    await tester.enterId('workout-finish-minutes', '30');
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tapId('workout-finish-save');
    expect(h.db.userActivityBox, isEmpty);
    expect(find.text(_l10n.gymNotLinked), findsOneWidget);
  });

  testWidgets('ticking an empty set takes over the last workout', (
    tester,
  ) async {
    await show(
      tester,
      arrange: () async {
        await workouts.saveSession(
          session('old', {
            bench: [done(60, 8)],
          }, start: DateTime(2026, 10)),
        );
        await workouts.saveSession(
          session('new', {
            bench: [const WorkoutSet()],
          }, minutes: null),
        );
      },
    );
    await tester.tapId('gym-resume');
    await tester.tap(find.byType(Checkbox));
    await settleStorage(tester);
    final [running, _] = await sessions(tester);
    expect(running.exercises.single.sets.single.toJson(), {
      'weightKg': 60.0,
      'count': 8,
      'isDone': true,
    });
    expect(
      tester
          .widget<EditableText>(find.byType(EditableText).first)
          .controller
          .text,
      '60',
    );
  });

  testWidgets('in pounds, what is typed is stored in kg', (tester) async {
    await show(
      tester,
      arrange: () async {
        await h.addConfig.setConfigBodyWeightUnit(BodyWeightUnit.lb);
        await workouts.saveSession(
          session('a', {
            bench: [const WorkoutSet()],
          }, minutes: null),
        );
      },
    );
    await tester.tapId('gym-resume');
    await tester.enterId('workout-weight-1-1', '100');
    await settleStorage(tester);
    final [running] = await sessions(tester);
    expect(
      running.exercises.single.sets.single.weightKg,
      closeTo(45.359237, 1e-3),
    );
  });

  testWidgets('discarding asks, then leaves nothing', (tester) async {
    await show(tester);
    await tester.tapId('gym-start-empty');
    await tester.tapId('workout-discard');
    await tester.tapId('physique-confirm-delete');
    expect(find.byType(WorkoutScreen), findsNothing);
    expect(await sessions(tester), isEmpty);
  });

  testWidgets('a routine is made, started and deleted', (tester) async {
    await show(tester);
    await tester.tapId('gym-routine-new');
    await tester.enterId('routine-name', 'Push day');
    await tester.tapId('workout-add-exercise');
    await tester.tapId('exercise-muscle-chest');
    await tester.tapId('exercise-push-up');
    expect(find.byType(Checkbox), findsNothing);
    await tester.tapId('routine-save');

    await tester.tapId('gym-routine-start-1');
    final [running] = await sessions(tester);
    expect(running.name, 'Push day');
    expect(running.exercises.single.exercise.id, 'push-up');
    await tester.pageBack();
    await settleStorage(tester);

    await tester.tapId('gym-routine-1');
    await tester.tapId('routine-delete');
    await tester.tapId('physique-confirm-delete');
    expect(await tester.runAsync(workouts.getRoutines), isEmpty);
    expect(await sessions(tester), hasLength(1));
  });

  testWidgets('a routine has a clock for the rests', (tester) async {
    await show(
      tester,
      home: const RoutineScreen(
        routine: Routine(
          id: 'push',
          name: 'Push day',
          exercises: [
            SessionExercise(bench, [WorkoutSet()]),
          ],
        ),
      ),
    );
    expect(find.text(_l10n.liveRestStart), findsOneWidget);
    await tester.tapId('rest-clock');
    expect(find.text('0:00'), findsOneWidget);
    await tester.tapId('rest-clock');
    expect(find.text(_l10n.restLast('0:00')), findsOneWidget);
    // It is no change to save.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('leaving a changed routine asks first', (tester) async {
    await show(tester);
    await tester.tapId('gym-routine-new');
    await tester.enterId('routine-name', 'x');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
  });

  testWidgets('an own exercise can be added', (tester) async {
    await show(tester);
    await tester.tapId('gym-start-empty');
    await tester.tapId('workout-add-exercise');
    await tester.enterId('exercise-search', 'Sled push');
    await tester.tapId('exercise-new');
    await tester.tapId('exercise-new-save');
    final [running] = await sessions(tester);
    expect(running.exercises.single.exercise.name, 'Sled push');
    final all = (await tester.runAsync(workouts.getExercises))!;
    expect(all, hasLength(builtInExercises.length + 1));
  });

  testWidgets('an own exercise can be renamed and deleted, a built-in one '
      'not', (tester) async {
    const sled = Exercise('sled', 'Sled psuh', MuscleGroup.legs);
    await show(
      tester,
      home: const ExercisePicker(browse: true),
      arrange: () async {
        await workouts.saveExercise(sled);
        await workouts.saveSession(
          session('a', {
            sled: [done(60, 8)],
          }),
        );
        await workouts.saveRoutine(
          const Routine(
            id: 'r',
            name: 'Legs',
            exercises: [
              SessionExercise(sled, [WorkoutSet()], goal: (from: 8, to: 12)),
            ],
          ),
        );
      },
    );
    expect(find.bySemanticsIdentifier('exercise-edit-dip'), findsNothing);
    await tester.enterId('exercise-search', 'sled');
    await tester.tapId('exercise-edit-sled');
    await tester.enterId('exercise-new-name', 'Sled push');
    await tester.tapId('exercise-new-save');
    expect(find.text('Sled push'), findsOneWidget);
    expect(
      (await sessions(tester)).single.exercises.single.exercise.name,
      'Sled push',
    );
    final [routine] = (await tester.runAsync(workouts.getRoutines))!;
    expect(routine.exercises.single.exercise.name, 'Sled push');
    expect(routine.exercises.single.goal, (from: 8, to: 12));

    await tester.tapId('exercise-edit-sled');
    await tester.tapId('exercise-delete');
    await tester.tapId('physique-confirm-delete');
    expect(find.text('Sled push'), findsNothing);
    expect(await sessions(tester), hasLength(1));
    expect(
      await tester.runAsync(workouts.getExercises),
      hasLength(builtInExercises.length),
    );
  });

  group('a finished workout', () {
    Future<void> save({
      Map<Exercise, List<WorkoutSet>>? exercises,
      ActivityLink link = ActivityLink.pending,
    }) async {
      await workouts.saveSession(
        session(
          'a',
          exercises ??
              {
                bench: [done(60, 8)],
              },
          link: link,
        ),
      );
      await locator<WorkoutActivityLinker>().link('a');
    }

    const screen = SessionScreen(id: 'a');

    testWidgets('shows its new records', (tester) async {
      await show(
        tester,
        home: screen,
        arrange: () async {
          await workouts.saveSession(
            session('old', {
              bench: [done(55, 8)],
            }, start: DateTime(2026, 10)),
          );
          await save();
        },
      );
      expect(find.text(_l10n.gymRecords), findsOneWidget);
      expect(find.text('60 kg'), findsOneWidget);
      expect(find.text('76 kg'), findsOneWidget);

      await tester.tapId('session-exercise-1');
      expect(find.text(_l10n.gymBest), findsOneWidget);
      expect(find.text('55 kg × 8'), findsOneWidget);
    });

    testWidgets('offers to keep one of two entries', (tester) async {
      await show(
        tester,
        home: screen,
        arrange: () async {
          await save();
          await h.logActivity(300, externalId: 'health-1');
        },
      );
      expect(find.text(_l10n.gymTwinTitle), findsOneWidget);
      await tester.tapId('session-twin-keep-workout');
      expect(find.text(_l10n.gymTwinTitle), findsNothing);
      expect(h.onlyActivity.externalId, isNull);
    });

    testWidgets('on a rest day only suggests the training targets', (
      tester,
    ) async {
      await show(
        tester,
        home: screen,
        arrange: () async {
          const fixed = DayTargets(
            kcal: FixedKcal(2000),
            macros: PercentMacros(),
          );
          await h.targets.saveProfile(
            const TargetProfile(
              standard: fixed,
              training: DayTargets(
                kcal: FixedKcal(2500),
                macros: PercentMacros(),
              ),
            ),
          );
          await save();
        },
      );
      expect(h.stored(GoalHarness.day).kcal, 2480);
      expect(find.text(_l10n.gymTraining), findsOneWidget);
      await tester.tapId('session-use-training');
      expect(find.text(_l10n.gymTraining), findsNothing);
      expect(h.stored(GoalHarness.day).kcal, 2980);
    });

    testWidgets('can be corrected and saved as a routine', (tester) async {
      await show(tester, home: screen, arrange: save);
      await tester.tapId('session-edit');
      await tester.enterId('workout-count-1-1', '9');
      await tester.enterId('session-edit-name', 'Chest');
      await tester.enterId('session-edit-minutes', '30');
      await settleStorage(tester);
      // Nothing before Save.
      expect((await sessions(tester)).single.name, 'Push');
      await tester.tapId('session-edit-save');
      expect(find.text('Chest'), findsOneWidget);
      expect(find.text(_l10n.gymMinutes(30)), findsOneWidget);
      expect(find.text('60 kg × 9'), findsOneWidget);
      expect((await sessions(tester)).single.link, ActivityLink.linked);
      // Half as long, half as much burned.
      expect(h.onlyActivity.duration, 30);
      expect(h.onlyActivity.burnedKcal, 240);

      await tester.tapId('session-save-routine');
      await tester.tapId('physique-text-ok');
      final [routine] = (await tester.runAsync(workouts.getRoutines))!;
      expect(routine.exercises.single.sets.single.isDone, isFalse);
    });

    testWidgets('leaving a correction asks, and keeps the workout as it was', (
      tester,
    ) async {
      await show(tester, home: screen, arrange: save);
      final before = (await sessions(tester)).single.toJson();
      await tester.tapId('session-edit');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);

      await tester.tapId('session-edit');
      await tester.tapId('workout-remove-exercise-1');
      // A workout with nothing in it is none.
      expect(
        tester
            .widget<TextButton>(
              find.descendant(
                of: find.bySemanticsIdentifier('session-edit-save'),
                matching: find.byType(TextButton),
              ),
            )
            .onPressed,
        isNull,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tapId('physique-confirm-discard');
      expect(find.byType(EditSessionScreen), findsNothing);
      expect((await sessions(tester)).single.toJson(), before);
    });

    testWidgets('gets an added set without a tick, and none that is empty', (
      tester,
    ) async {
      await show(tester, home: screen, arrange: save);
      await tester.tapId('session-edit');
      expect(find.byType(Checkbox), findsNothing);
      await tester.tapId('workout-add-set-1');
      await tester.enterId('workout-count-1-2', '6');
      await tester.tapId('workout-add-set-1');
      await tester.enterId('workout-weight-1-3', '');
      await tester.enterId('workout-count-1-3', '');
      await tester.tapId('session-edit-save');
      final [session] = await sessions(tester);
      expect(session.exercises.single.sets.map((set) => set.count), [8, 6]);
      expect(session.countingSets, 2);
    });

    testWidgets('is deleted with its activity, or without', (tester) async {
      for (final both in [true, false]) {
        await show(tester, home: screen, arrange: save);
        await tester.tapId('session-delete');
        if (!both) await tester.tap(find.byType(Switch));
        await tester.pumpAndSettle();
        await tester.tapId('physique-confirm-delete');
        expect(await sessions(tester), isEmpty);
        expect(h.db.userActivityBox, hasLength(both ? 0 : 1));
        await tester.pumpWidget(const SizedBox());
        await tester.runAsync(h.dispose);
      }
    });

    testWidgets('opens from the history of an exercise', (tester) async {
      await show(
        tester,
        home: const ExerciseHistoryScreen(exercise: bench),
        arrange: save,
      );
      await tester.tap(find.byIcon(Icons.chevron_right_rounded).last);
      await settleStorage(tester);
      expect(find.byType(SessionScreen), findsOneWidget);
    });
  });

  group('records', () {
    Future<void> old({double weightKg = 55}) => workouts.saveSession(
      session('old', {
        bench: [done(weightKg, 8)],
      }, start: DateTime(2026, 10)),
    );
    Future<void> finishRunning(WidgetTester tester) async {
      await tester.tapId('gym-resume');
      await tester.tapId('workout-finish');
      await tester.enterId('workout-finish-minutes', '45');
      await tester.tapId('workout-finish-save');
    }

    Future<void> running() => workouts.saveSession(
      session('a', {
        bench: [done(60, 8)],
      }, minutes: null),
    );

    testWidgets('are told once, when the workout is finished', (tester) async {
      await show(
        tester,
        arrange: () async {
          await old();
          await running();
        },
      );
      await finishRunning(tester);
      expect(find.text(_l10n.recordsNew(2)), findsOneWidget);
      expect(
        find.textContaining(_l10n.progressBefore('55 kg')),
        findsOneWidget,
      );
      await tester.tap(find.text('OK'));
      await settleStorage(tester);
      expect(find.text(_l10n.recordsNew(2)), findsNothing);
      expect(find.byType(SessionScreen), findsOneWidget);
    });

    testWidgets('are not told when there are none', (tester) async {
      await show(
        tester,
        arrange: () async {
          await old(weightKg: 70);
          await running();
        },
      );
      await finishRunning(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(SessionScreen), findsOneWidget);
    });

    testWidgets('are listed by month and by exercise', (tester) async {
      await show(
        tester,
        arrange: () async {
          await old();
          await workouts.saveSession(
            session('a', {
              bench: [done(60, 8)],
              pullUp: [done(null, 8)],
            }),
          );
        },
      );
      await tester.tapId('gym-records');
      expect(find.text('October 2026'), findsOneWidget);
      expect(find.text(bench.name), findsNWidgets(2));
      expect(find.text(pullUp.name), findsNothing);
      await tester.tapId('records-exercises');
      expect(find.text(pullUp.name), findsOneWidget);
      await tester.tap(find.text(bench.name));
      await settleStorage(tester);
      expect(find.text(_l10n.recordsProgress), findsOneWidget);
    });

    testWidgets('and the muscle map open from the tab', (tester) async {
      await show(tester);
      await tester.tapId('gym-muscles');
      expect(find.byType(MuscleMap), findsOneWidget);
    });

    testWidgets('say how to get one while there are none', (tester) async {
      await show(tester);
      await tester.tapId('gym-records');
      expect(find.text(_l10n.recordsEmpty), findsOneWidget);
      await tester.tapId('records-exercises');
      expect(find.text(_l10n.recordsNoExercises), findsOneWidget);
    });
  });

  testWidgets('a workout deleted right after finishing it leaves the history', (
    tester,
  ) async {
    await show(
      tester,
      arrange: () => workouts.saveSession(
        session('a', {
          bench: [done(60, 8)],
        }, minutes: null),
      ),
    );
    await tester.tapId('gym-resume');
    await tester.tapId('workout-finish');
    await tester.tapId('workout-finish-save');
    await tester.tapId('session-delete');
    await tester.tapId('physique-confirm-delete');
    expect(find.text(_l10n.gymHistoryEmpty), findsOneWidget);
  });

  testWidgets('Today leads back to a running workout, and only then', (
    tester,
  ) async {
    await show(
      tester,
      home: Scaffold(
        body: Builder(
          builder: (context) => ListView(children: physiqueOSTodayTop(context)),
        ),
      ),
      arrange: () => workouts.saveSession(session('a', {}, minutes: null)),
    );
    await tester.tapId('home-workout-resume');
    await tester.tapId('workout-discard');
    await tester.tapId('physique-confirm-delete');
    expect(find.bySemanticsIdentifier('home-workout-resume'), findsNothing);
  });

  testWidgets('another profile has its own gym', (tester) async {
    await show(tester, arrange: () => workouts.saveSession(session('a', {})));
    expect(find.bySemanticsIdentifier('gym-session-1'), findsOneWidget);
    await tester.runAsync(() => h.switchTo('_b'));
    await settleStorage(tester);
    expect(find.text(_l10n.gymHistoryEmpty), findsOneWidget);
  });

  for (final (name, locale, scale) in [
    ('twice the text size', const Locale('en'), 2.0),
    ('Arabic', const Locale('ar'), 1.0),
  ]) {
    testWidgets('fits a narrow phone with $name', (tester) async {
      await show(
        tester,
        locale: locale,
        textScale: scale,
        size: const Size(320, 640),
        arrange: () async {
          await workouts.saveSession(
            session('a', {
              bench: [done(60, 8)],
            }),
          );
          await workouts.saveSession(
            session('b', {
              bench: [done(60, 8)],
            }, minutes: null),
          );
        },
      );
      await tester.tapId('gym-resume');
      expect(tester.takeException(), isNull);
      await tester.tapId('workout-finish');
      expect(tester.takeException(), isNull);
    });

    testWidgets('records fit a narrow phone with $name', (tester) async {
      await show(
        tester,
        locale: locale,
        textScale: scale,
        size: const Size(320, 640),
        home: const RecordsScreen(),
        arrange: () async {
          for (final (id, day, kg) in [('a', 1, 60.0), ('b', 2, 162.5)]) {
            await workouts.saveSession(
              session(id, {
                bench: [done(kg, 8), done(30, 12 + day)],
              }, start: DateTime(2026, 10, day)),
            );
          }
        },
      );
      expect(find.byType(RecordTile), findsWidgets);
      expect(tester.takeException(), isNull);
      NewRecordsDialog.showFor(tester.element(find.byType(ListView)), 'b');
      await settleStorage(tester);
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byType(TextButton));
      await settleStorage(tester);
      await tester.tapId('records-exercises');
      expect(find.text(bench.name), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
