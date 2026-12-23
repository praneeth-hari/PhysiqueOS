// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/physiqueos/features/plan_import/data/pdf_text.dart';
import 'package:opennutritracker/physiqueos/features/plan_import/domain/exercise_matcher.dart';
import 'package:opennutritracker/physiqueos/features/plan_import/domain/page_text.dart';
import 'package:opennutritracker/physiqueos/features/plan_import/domain/plan_draft.dart';
import 'package:opennutritracker/physiqueos/features/plan_import/domain/plan_reader.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';

import 'sample_plan.dart';

Future<PlanContent> read(List<List<Put>> pages) async =>
    readPlan(await readPdfText(pdfOf(pages)));

/// One text per line, from the left.
Future<PlanContent> readLines(List<String> lines) => read([
  [for (final (i, line) in lines.indexed) (40, 40 + i * 14, line)],
]);

String lift(PlanLift lift) =>
    '${lift.name} ${lift.sets}x${lift.from}-${lift.to}';

final matcher = ExerciseMatcher([
  for (final exercise in builtInExercises)
    (exercise: exercise, names: [exercise.name]),
]);

String idOf(String name) => matcher.find(name).map((e) => e.id).join(' ');

void main() {
  group('the text of a PDF', () {
    Future<List<String>> textOf(Uint8List pdf) async => [
      for (final line in await readPdfText(pdf))
        line.cells.map((cell) => cell.text).join(' | '),
    ];

    test('comes from top to bottom, a gap ending a cell', () async {
      final pdf = pdfWith([
        r'BT /F1 10 Tf 1 0 0 1 200 700 Tm (4 \327 8\22612) Tj '
            r'1 0 0 1 40 700 Tm [(S) -20 (quat) -300 (rack)] TJ '
            r'1 0 0 1 40 720 Tm (Upper \(A\)) Tj 0 -40 Td <4F4B> Tj ET',
      ]);

      expect(await textOf(pdf), ['Upper (A)', 'Squat rack | 4 × 8–12', 'OK']);
    });

    test('follows scaling, forms inside pages and skips pictures', () async {
      final pdf = pdfWith([
        'q 0.5 0 0 0.5 0 421 cm BT /F1 20 Tf 80 800 Td (Half) Tj ET Q '
            'BI /W 1 /H 1 ID (Tj) x EI BT /F1 10 Tf 40 300 Td (Below) Tj ET',
      ]);
      final lines = await readPdfText(pdf);

      expect(
        [for (final line in lines) line.cells.single.text],
        ['Half', 'Below'],
      );
      expect(lines.first.size, 10);
      expect(lines.first.cells.single.left, 40);
      expect(lines.first.y, 842 - 821);
    });

    test('knows letters by their map, and by what is said of them', () async {
      final pdf = pdfWith(
        [
          'BT /F1 10 Tf 40 700 Td <0001000200020003> Tj '
              '/Span<</ActualText <FEFF2013>>> BDC <0009> Tj EMC <0004> Tj ET',
        ],
        font:
            '<</Type/Font/Subtype/Type0/Encoding/Identity-H'
            '/DescendantFonts[5 0 R]/ToUnicode 4 0 R>>',
        more: [
          stream(
            '1 begincodespacerange <0000> <FFFF> endcodespacerange '
            '1 beginbfchar <0001> <0045> endbfchar '
            '2 beginbfrange <0002> <0003> <0067> <0004> <0004> [<00BD>] '
            'endbfrange',
          ),
          '<</Type/Font/Subtype/CIDFontType2/DW 500/W[1[600] 2 4 500]>>',
        ],
      );

      expect(await textOf(pdf), ['Eggh–½']);
    });

    test('says why a file cannot be read', () async {
      Matcher fails(PlanFileFault fault) => throwsA(
        isA<PlanFileProblem>().having((e) => e.fault, 'fault', fault),
      );

      expect(
        readPdfText(latin1.encode('Not a PDF')),
        fails(PlanFileFault.unreadable),
      );
      expect(readPdfText(Uint8List(0)), fails(PlanFileFault.unreadable));
      expect(readPdfText(pdfWith([''])), fails(PlanFileFault.noText));
      expect(
        readPdfText(pdfWith(['BT ET'], trailer: '/Encrypt<</V 1>>')),
        fails(PlanFileFault.locked),
      );
    });
  });

  group('a plan with tables', () {
    late PlanContent plan;
    setUpAll(() async => plan = await read(samplePages));

    test('has its training days, and no others', () {
      expect(plan.workouts.map((day) => day.weekday), [1, 4]);
      expect(plan.workouts.map((day) => day.focus), [
        'Legs + Core',
        'Everything',
      ]);
    });

    test('has its exercises, over two lines and in seconds too', () {
      expect(plan.workouts[0].lifts.map(lift), [
        'Squat 4x6-8',
        'Pendulum squat or leg press 3x10-12',
      ]);
      expect(plan.workouts[1].lifts.map(lift), [
        'Zercher carry walk 2x30-45',
        'Lat pulldown 3x8-8',
      ]);
      expect(plan.workouts[1].lifts.map((l) => l.isTimed), [true, false]);
    });

    test("is checked against the plan's own number of sets", () {
      expect(plan.workouts.map((day) => day.statedSets), [7, 9]);
      expect(plan.workouts.map((day) => day.addsUp), [true, false]);
    });

    test('has its meals over the page break, without what is no food', () {
      expect(plan.meals.map((meal) => (meal.when, meal.type, meal.food)), [
        (
          '8:00 am',
          IntakeTypeEntity.breakfast,
          'Porridge: 80 g oats (~2 cups), over-ripe banana',
        ),
        ('1:00 pm', IntakeTypeEntity.lunch, '200 g rice + 100 g lentils'),
        ('7:30 pm', IntakeTypeEntity.dinner, 'Black tea'),
      ]);
    });

    test("has the plan's numbers, the middle of a range, and no others", () {
      List<double?> numbers(PlanNumbers n) => [
        n.kcal,
        n.protein,
        n.carbs,
        n.fat,
      ];

      expect(plan.meals.map((meal) => numbers(meal.numbers)), [
        [410, 20, 60, 8],
        [1050, 40, 180, 9],
        [2, null, null, null],
      ]);
      expect(numbers(plan.daily!), [1462, 60, 240, 17]);
    });
  });

  group('other ways to write a plan', () {
    test('days as headings, and sets in words', () async {
      final plan = await readLines([
        'Monday - Push',
        'Bench press 4x8',
        'Overhead press – 3 sets of 8 to 10 reps',
        '• Push-ups: 3 x AMRAP',
        'Day 3: Pull',
        'Barbell row: 3 x 8-10',
        'Remember to drink.',
      ]);

      expect(plan.workouts.map((d) => (d.weekday, d.focus)), [
        (1, 'Push'),
        (3, 'Pull'),
      ]);
      expect(plan.workouts[0].lifts.map(lift), [
        'Bench press 4x8-8',
        'Overhead press 3x8-10',
        'Push-ups 3xnull-null',
      ]);
      expect(plan.meals, isEmpty);
    });

    test('sets and repetitions in columns of their own', () async {
      final plan = await read([
        [
          (40, 40, 'Tuesday: Upper body'),
          (40, 60, 'Exercise'),
          (250, 60, 'Sets'),
          (320, 60, 'Reps'),
          (40, 75, 'Bench press'),
          (255, 75, '4'),
          (322, 75, '6-8'),
          (40, 90, 'Plank'),
          (255, 90, '3'),
          (322, 90, '40 sec'),
        ],
      ]);

      expect(plan.workouts.single.weekday, 2);
      expect(plan.workouts.single.focus, 'Upper body');
      expect(plan.workouts.single.lifts.map(lift), [
        'Bench press 4x6-8',
        'Plank 3x40-40',
      ]);
    });

    test('meals in lines, without numbers it does not give', () async {
      final plan = await readLines([
        'Breakfast: 3 eggs, 2 slices of toast (350 kcal)',
        'Evening snack - an apple',
        'Dinner by day',
      ]);

      expect(plan.meals.map((m) => (m.type, m.food, m.numbers.kcal)), [
        (IntakeTypeEntity.breakfast, '3 eggs, 2 slices of toast', 350.0),
        (IntakeTypeEntity.snack, 'an apple', null),
      ]);
      expect(plan.workouts, isEmpty);
    });

    test('a text without a plan has nothing', () async {
      final plan = await readLines([
        'Sunday was a rest day.',
        'We ran 3 x this week, 10 to 12 km.',
        'Calories matter.',
      ]);

      expect(plan.isEmpty, isTrue);
    });
  });

  group('the exercise a name means', () {
    test('is found however it is written', () {
      expect(idOf('Bench Press'), 'bench-press');
      expect(idOf('Flat press'), 'bench-press');
      expect(idOf('Lat pull-downs'), 'lat-pulldown');
      expect(idOf('Romanian Deadlifts (light)'), 'romanian-deadlift');
      expect(idOf('Standing calf raises'), 'calf-raise');
      expect(idOf('Strict crunch, 3-sec hold'), 'crunch');
      expect(idOf('Kneeling cable fly'), 'cable-fly');
    });

    test('is each of a choice', () {
      expect(idOf('Pull-up or pulldown'), 'pull-up lat-pulldown');
      expect(idOf('Pendulum squat or leg press'), 'leg-press');
      expect(idOf('Barbell or dumbbell curl'), 'barbell-curl dumbbell-curl');
    });

    test('is never one that only sounds like it', () {
      for (final name in [
        'Reverse crunch',
        'Wrist curl',
        'Lying leg raise',
        'Hack squat',
        'Upright row',
        'Zercher carry walk',
      ]) {
        expect(idOf(name), isEmpty, reason: name);
      }
    });
  });

  test('an exercise the app does not know is added, or asked for', () async {
    final draft = PlanDraft.of(
      await readLines([
        'Mon',
        'Lying leg raise: 3 x 12-20',
        'Wall sit squat hold: 3 x 45 sec',
        'Zercher carry walk: 2 x 30',
      ]),
      matcher,
    );
    final lifts = draft.workouts.single.lifts;

    expect(lifts.map((l) => l.exercise?.name), [
      'Lying leg raise',
      'Wall sit squat hold',
      null,
    ]);
    expect(lifts.map((l) => l.exercise?.muscle), [
      MuscleGroup.core,
      MuscleGroup.legs,
      null,
    ]);
    expect(lifts.map((l) => l.exercise?.kind), [
      ExerciseKind.bodyweight,
      ExerciseKind.timed,
      null,
    ]);
    expect(lifts[0].isNew, isTrue);
    expect(draft.isComplete, isFalse);
  });
}
