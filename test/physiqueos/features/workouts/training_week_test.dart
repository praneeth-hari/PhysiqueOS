// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/exercise_library.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/training_plan.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/training_week.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout_plan.dart';

import 'workout_test.dart' show done, plank, session;

/// Monday 12 October 2026 is the first day of the week looked at.
final _monday = DateTime(2026, 10, 12);
DateTime _day(int weekday) => addDays(_monday, weekday - 1);

final _routines = {
  for (final day in PlanDay.values)
    day.routineId: Routine(
      id: day.routineId,
      name: day.name,
      exercises: day.exercises,
    ),
};

TrainingPlan _plan(WorkoutPlan split, {Set<int>? weekdays, DateTime? since}) =>
    TrainingPlan(
      weekdays: weekdays ?? split.weekdays,
      routineIds: [for (final day in split.workouts) day.routineId],
      since: since ?? DateTime(2026, 9, 28),
    );

/// The whole workout, on a day of the week. 0 is last Sunday.
DoneWorkout _did(int weekday, PlanDay workout, {bool withId = true}) {
  final day = _day(weekday);
  return (
    day: day,
    session: WorkoutSession(
      id: '$weekday-${workout.name}',
      name: workout.name,
      start: day.add(const Duration(hours: 18)),
      end: day.add(const Duration(hours: 19)),
      routineId: withId ? workout.routineId : null,
      exercises: [
        for (final planned in workout.exercises)
          planned.withSets([
            for (final set in planned.sets) done(40, set.count!),
          ]),
      ],
    ),
  );
}

TrainingWeek _week(
  TrainingPlan plan,
  int today, {
  List<DoneWorkout> did = const [],
  WeekChange? change,
  Map<String, Routine>? routines,
}) => TrainingWeek.of(
  plan: plan,
  change: change,
  routines: routines ?? _routines,
  done: did,
  today: _day(today),
  musclesOf: ExerciseLibrary.empty.musclesOf,
);

/// "2 upperA" for upper A on Tuesday
List<String> _brief(TrainingWeek week) => [
  for (final (:day, :workout) in week.suggestion!.workouts)
    '${day.weekday} ${workout.routine.name}',
];
List<String> _states(TrainingWeek week) => [
  for (final (:day, :routine, :state) in week.workouts)
    '${day.weekday} ${routine.name} ${state.name}',
];
List<String> _skipped(TrainingWeek week) => [
  for (final workout in week.suggestion!.skipped) workout.routine.name,
];

void main() {
  final fullBody = _plan(WorkoutPlan.fullBody);
  final upperLower = _plan(WorkoutPlan.upperLower);
  final pushPullLegs = _plan(WorkoutPlan.pushPullLegs);

  group('the plan', () {
    List<String> week(TrainingPlan plan, DateTime monday) => [
      for (final (:day, :routineId) in plan.weekOf(monday))
        '${day.weekday} ${_routines[routineId]!.name}',
    ];

    test('goes on with the next workout in the next week', () {
      final first = DateTime(2026, 9, 28);
      expect(week(fullBody, first), [
        '1 fullBodyA',
        '3 fullBodyB',
        '5 fullBodyA',
      ]);
      expect(week(fullBody, addDays(first, 7)), [
        '1 fullBodyB',
        '3 fullBodyA',
        '5 fullBodyB',
      ]);
      expect(week(upperLower, first), week(upperLower, addDays(first, 7)));
      expect(week(fullBody, addDays(first, -7)), isEmpty);
    });

    test('starts on its day, not before', () {
      final plan = _plan(WorkoutPlan.upperLower, since: _day(4));
      expect(week(plan, _monday), ['4 upperB', '5 lowerB']);
      expect(_week(plan, 4).suggestion, isNull);
    });

    test('knows its longest run, also over the weekend', () {
      expect(fullBody.longestRun, 1);
      expect(upperLower.longestRun, 2);
      expect(pushPullLegs.longestRun, 6);
      expect(_plan(WorkoutPlan.fullBody, weekdays: {1, 6, 7}).longestRun, 3);
    });

    test('is stored whole', () {
      final back = TrainingPlan.fromJson(upperLower.toJson());
      expect(back.weekdays, upperLower.weekdays);
      expect(back.routineIds, upperLower.routineIds);
      expect(back.since, upperLower.since);
    });
  });

  group('a workout', () {
    test('is missed once its day has passed', () {
      expect(_week(upperLower, 1).missed, isEmpty);
      expect(_week(upperLower, 1).dueToday!.routine.name, 'upperA');
      final week = _week(upperLower, 2);
      expect(_states(week), [
        '1 upperA missed',
        '2 lowerA planned',
        '4 upperB planned',
        '5 lowerB planned',
      ]);
    });

    test('is done on whatever day of the week it was done', () {
      final week = _week(
        upperLower,
        3,
        did: [_did(2, PlanDay.upperA), _did(3, PlanDay.lowerA, withId: false)],
      );
      expect(week.missed, isEmpty);
      expect(week.suggestion, isNull);
    });

    test('is done when the user did another one that day', () {
      final other = session('x', {
        plank: [done(null, 60)],
      }, start: _day(1));
      expect(
        _week(upperLower, 2, did: [(day: _day(1), session: other)]).missed,
        isEmpty,
      );
    });

    test('is not done without a finished set', () {
      final nothing = session('x', {plank: []}, start: _day(1));
      final running = session(
        'y',
        {
          plank: [done(null, 60)],
        },
        start: _day(1),
        minutes: null,
      );
      for (final session in [nothing, running]) {
        expect(
          _week(upperLower, 2, did: [(day: _day(1), session: session)]).missed,
          hasLength(1),
        );
      }
    });

    test('is not done by swapping it with the one of the next day', () {
      final week = _week(upperLower, 2, did: [_did(1, PlanDay.lowerA)]);
      expect(_states(week).take(2), ['1 upperA missed', '2 lowerA done']);
    });

    test('is planned no more once its routine is deleted', () {
      final week = _week(
        upperLower,
        2,
        routines: {..._routines}..remove(PlanDay.upperA.routineId),
      );
      expect(week.missed, isEmpty);
      expect(week.workouts, hasLength(3));
    });
  });

  group('after a missed workout', () {
    test('full body keeps all three, with a rest day between', () {
      final week = _week(fullBody, 2);
      expect(_brief(week), ['2 fullBodyA', '4 fullBodyB', '6 fullBodyA']);
      expect(_skipped(week), isEmpty);
    });

    test('upper and lower body keep all four', () {
      final week = _week(upperLower, 2);
      expect(_brief(week), ['2 lowerA', '3 upperA', '5 lowerB', '6 upperB']);
    });

    test('push, pull, legs leaves it out rather than the day of rest', () {
      final week = _week(pushPullLegs, 2);
      expect(week.suggestion!.movesAny, isFalse);
      expect(_skipped(week), ['push']);
      expect(week.suggestion!.coversSkipped, isTrue);
    });

    test('nothing moves to a day with too little rest', () {
      // Friday's full body on Sunday would be a day before Monday's.
      final week = _week(
        fullBody,
        7,
        did: [_did(1, PlanDay.fullBodyA), _did(3, PlanDay.fullBodyB)],
      );
      expect(week.suggestion!.workouts, isEmpty);
      expect(_skipped(week), ['fullBodyA']);
    });

    test('today is taken once the user has trained', () {
      final week = _week(upperLower, 2, did: [_did(2, PlanDay.lowerA)]);
      expect(
        week.suggestion!.workouts.map((placed) => placed.day.weekday),
        isNot(contains(2)),
      );
    });

    // Every split, on every day, whatever was done until then.
    test('a suggestion always keeps the rules', () {
      var moved = 0;
      for (final plan in [fullBody, upperLower, pushPullLegs]) {
        final planned = plan.weekOf(_monday);
        final last = [
          for (final workout in plan.weekOf(addDays(_monday, -7)))
            _did(
              daysBetween(_monday, workout.day) + 1,
              PlanDay.values.firstWhere(
                (d) => d.routineId == workout.routineId,
              ),
            ),
        ];
        for (var today = 1; today <= 7; today++) {
          final before = [
            for (final workout in planned)
              if (workout.day.isBefore(_day(today))) workout,
          ];
          for (var mask = 0; mask < 1 << before.length; mask++) {
            final did = [
              ...last,
              for (final (index, workout) in before.indexed)
                if (mask >> index & 1 == 1)
                  _did(
                    workout.day.weekday,
                    PlanDay.values.firstWhere(
                      (d) => d.routineId == workout.routineId,
                    ),
                  ),
            ];
            final week = _week(plan, today, did: did);
            final suggestion = week.suggestion;
            expect(suggestion == null, week.missed.isEmpty);
            if (suggestion == null) continue;
            if (suggestion.movesAny) moved++;
            final reason = '${plan.routineIds.first} $today $mask';
            final days = [for (final placed in suggestion.workouts) placed.day];
            // One workout a day, none in the past, each one once.
            expect(days.toSet(), hasLength(days.length), reason: reason);
            expect(days.any((day) => day.isBefore(_day(today))), isFalse);
            expect(days.any((day) => day.isAfter(_day(7))), isFalse);
            final open = week.workouts.where(
              (w) => w.state != WorkoutState.done,
            );
            expect(
              suggestion.workouts.length + suggestion.skipped.length,
              open.length,
              reason: reason,
            );
            // Never more days in a row than the plan has, where any moved.
            if (!suggestion.movesAny) continue;
            final trained = {
              for (final workout in did) workout.day,
              ...days,
              for (final next in plan.weekOf(addDays(_monday, 7))) next.day,
            };
            for (final placed in suggestion.workouts) {
              if (placed.day == placed.workout.day) continue;
              var run = 1;
              for (var d = 1; trained.contains(addDays(placed.day, d)); d++) {
                run++;
              }
              for (var d = 1; trained.contains(addDays(placed.day, -d)); d++) {
                run++;
              }
              expect(run, lessThanOrEqualTo(plan.longestRun), reason: reason);
            }
          }
        }
      }
      expect(moved, greaterThan(10));
    });
  });

  group('the user decides', () {
    test('an accepted week is the new one, and stored whole', () {
      final week = _week(upperLower, 2);
      final change = WeekChange.fromJson(week.asSuggested.toJson());
      final after = _week(upperLower, 2, change: change);
      expect(after.isChanged, isTrue);
      expect(after.suggestion, isNull);
      expect(_states(after), [
        '2 lowerA planned',
        '3 upperA planned',
        '5 lowerB planned',
        '6 upperB planned',
      ]);
      // Missed again, it asks again.
      final later = _week(
        upperLower,
        4,
        change: change,
        did: [_did(2, PlanDay.lowerA)],
      );
      expect(later.missed.single.routine.name, 'upperA');
      expect(later.suggestion, isNotNull);
    });

    test('a kept week moves nothing and asks no more', () {
      final week = _week(upperLower, 2);
      expect(_states(_week(upperLower, 2, change: week.withoutMissed)), [
        '1 upperA skipped',
        '2 lowerA planned',
        '4 upperB planned',
        '5 lowerB planned',
      ]);
    });

    test('a change does not reach the next week', () {
      expect(_states(_week(upperLower, 1)), hasLength(4));
      expect(_week(upperLower, 1).isChanged, isFalse);
    });
  });
}
