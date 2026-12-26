// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/exercises_editor.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_labels.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

void main() {
  testWidgets("the plan's reps are a hint until the user enters their own", (
    tester,
  ) async {
    var changed = const <SessionExercise>[];
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          ...PhysiqueStrings.localizationsDelegates,
          S.delegate,
        ],
        supportedLocales: PhysiqueStrings.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: ExercisesEditor(
              initial: [
                SessionExercise(
                  builtInExercises.first,
                  const [WorkoutSet(count: 8), WorkoutSet(count: 12)],
                  goal: (from: 8, to: 12),
                ),
              ],
              unit: LiftUnit.kg,
              canTick: true,
              onChanged: (exercises) => changed = exercises,
            ),
          ),
        ),
      ),
    );
    TextField reps(int set) => tester.widget(
      find.descendant(
        of: find.bySemanticsIdentifier('workout-count-1-$set'),
        matching: find.byType(TextField),
      ),
    );

    expect(reps(1).controller!.text, '');
    expect(reps(1).decoration!.hintText, '8–12');
    // Another number than the plan's was entered by the user.
    expect(reps(2).controller!.text, '12');

    // Ticked without typing, it keeps and shows the plan's low end.
    await tester.tap(find.byType(Checkbox).first);
    await tester.pump();
    expect(reps(1).controller!.text, '8');
    expect(changed.single.sets.first.count, 8);
  });

  testWidgets("reps typed equal to the plan's low end are still shown", (
    tester,
  ) async {
    var changed = const <SessionExercise>[];
    Widget editor(List<SessionExercise> initial) => MaterialApp(
      localizationsDelegates: const [
        ...PhysiqueStrings.localizationsDelegates,
        S.delegate,
      ],
      supportedLocales: PhysiqueStrings.supportedLocales,
      home: Scaffold(
        body: SingleChildScrollView(
          child: ExercisesEditor(
            key: UniqueKey(),
            initial: initial,
            unit: LiftUnit.kg,
            onChanged: (exercises) => changed = exercises,
          ),
        ),
      ),
    );
    final reps = find.descendant(
      of: find.bySemanticsIdentifier('workout-count-1-1'),
      matching: find.byType(TextField),
    );
    await tester.pumpWidget(
      editor([
        SessionExercise(
          builtInExercises.first,
          const [WorkoutSet(count: 10)],
          goal: (from: 10, to: 15),
        ),
      ]),
    );

    await tester.enterText(reps, '10');
    // Stored, read again and opened anew, as after Save.
    await tester.pumpWidget(
      editor([SessionExercise.fromJson(changed.single.toJson())]),
    );

    expect(tester.widget<TextField>(reps).controller!.text, '10');
  });
}
