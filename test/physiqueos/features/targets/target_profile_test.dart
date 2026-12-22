// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_profile.dart';

const _full = TargetProfile(
  standard: DayTargets(kcal: FixedKcal(2200), macros: PercentMacros()),
  training: DayTargets(
    kcal: FixedKcal(2600),
    macros: GramMacros(carbs: 320, fat: 70, protein: 170),
  ),
  rest: DayTargets(
    kcal: CalculatedKcal(),
    macros: BodyWeightMacros(proteinPerKg: 2, fat: FatPercent(0.3)),
  ),
  schedule: {
    DateTime.monday: TargetDayType.training,
    DateTime.sunday: TargetDayType.rest,
  },
);

Map<String, dynamic> _stored(TargetProfile profile) =>
    jsonDecode(jsonEncode(profile.toJson())) as Map<String, dynamic>;

void main() {
  test('survives a JSON round trip in every mode', () {
    final read = TargetProfile.fromJson(_stored(_full));

    expect(read.standard, _full.standard);
    expect(read.training, _full.training);
    expect(read.rest, _full.rest);
    expect(read.schedule, _full.schedule);

    const perKg = TargetProfile(
      standard: DayTargets(
        kcal: CalculatedKcal(),
        macros: BodyWeightMacros(proteinPerKg: 1.8, fat: FatPerKg(0.9)),
      ),
    );
    final readPerKg = TargetProfile.fromJson(_stored(perKg));
    expect(readPerKg.standard, perKg.standard);
    expect(readPerKg.training, isNull);
    expect(readPerKg.rest, isNull);
  });

  test('a new profile follows upstream; any own target does not', () {
    expect(const TargetProfile().followsUpstream, isTrue);
    // A schedule alone changes no goal.
    expect(
      const TargetProfile(
        schedule: {DateTime.monday: TargetDayType.training},
      ).followsUpstream,
      isTrue,
    );
    expect(_full.followsUpstream, isFalse);
    expect(
      const TargetProfile(
        rest: DayTargets(kcal: FixedKcal(1800), macros: PercentMacros()),
      ).followsUpstream,
      isFalse,
    );
  });

  test('the schedule picks the day type by weekday', () {
    expect(
      _full.scheduledTypeOf(DateTime(2026, 10, 12)), // Monday
      TargetDayType.training,
    );
    expect(
      _full.scheduledTypeOf(DateTime(2026, 10, 14)), // Wednesday
      TargetDayType.standard,
    );
    expect(
      _full.scheduledTypeOf(DateTime(2026, 10, 18)), // Sunday
      TargetDayType.rest,
    );
  });

  test('training and rest fall back to the standard day', () {
    const profile = TargetProfile(
      standard: DayTargets(kcal: FixedKcal(2200), macros: PercentMacros()),
    );
    for (final type in TargetDayType.values) {
      expect(profile.targetsFor(type), profile.standard);
    }
    expect(_full.targetsFor(TargetDayType.training), _full.training);
    expect(_full.targetsFor(TargetDayType.rest), _full.rest);
  });

  group('range', () {
    for (final (name, targets) in const [
      ('kcal too low', DayTargets(kcal: FixedKcal(499), macros: _percent)),
      ('kcal too high', DayTargets(kcal: FixedKcal(15001), macros: _percent)),
      (
        'kcal not a number',
        DayTargets(kcal: FixedKcal(double.nan), macros: _percent),
      ),
      (
        'negative grams',
        DayTargets(
          kcal: CalculatedKcal(),
          macros: GramMacros(carbs: -1, fat: 60, protein: 100),
        ),
      ),
      (
        'infinite grams',
        DayTargets(
          kcal: CalculatedKcal(),
          macros: GramMacros(carbs: 1, fat: double.infinity, protein: 100),
        ),
      ),
      (
        'protein per kg too high',
        DayTargets(
          kcal: CalculatedKcal(),
          macros: BodyWeightMacros(proteinPerKg: 6.1, fat: FatPerKg(1)),
        ),
      ),
      (
        'fat per kg too high',
        DayTargets(
          kcal: CalculatedKcal(),
          macros: BodyWeightMacros(proteinPerKg: 2, fat: FatPerKg(5.1)),
        ),
      ),
      (
        'fat over 100 percent',
        DayTargets(
          kcal: CalculatedKcal(),
          macros: BodyWeightMacros(proteinPerKg: 2, fat: FatPercent(1.01)),
        ),
      ),
    ]) {
      test('rejects $name on any day type', () {
        expect(TargetProfile(standard: targets).isValid, isFalse);
        expect(TargetProfile(training: targets).isValid, isFalse);
        expect(TargetProfile(rest: targets).isValid, isFalse);
      });
    }

    test('accepts the limits', () {
      for (final kcal in [FixedKcal.min, FixedKcal.max]) {
        expect(
          TargetProfile(
            standard: DayTargets(kcal: FixedKcal(kcal), macros: _percent),
          ).isValid,
          isTrue,
        );
      }
    });

    test('rejects a weekday that does not exist', () {
      expect(
        const TargetProfile(schedule: {8: TargetDayType.rest}).isValid,
        isFalse,
      );
    });
  });

  group('fromJson throws a FormatException for', () {
    final broken = <String, void Function(Map<String, dynamic>)>{
      'a newer version': (json) => json['version'] = 2,
      'a missing standard day': (json) => json.remove('standard'),
      'an unknown kcal mode': (json) =>
          (json['standard'] as Map)['kcal'] = {'mode': 'x'},
      'an unknown macro mode': (json) =>
          (json['standard'] as Map)['macros'] = {'mode': 'x'},
      'a kcal that is text': (json) =>
          (json['standard'] as Map)['kcal'] = {'mode': 'fixed', 'kcal': '2200'},
      'a kcal out of range': (json) =>
          (json['standard'] as Map)['kcal'] = {'mode': 'fixed', 'kcal': -5},
      'an unknown day type': (json) => json['schedule'] = {'1': 'x'},
      'a weekday that is text': (json) => json['schedule'] = {'mon': 'rest'},
    };
    for (final MapEntry(:key, value: change) in broken.entries) {
      test(key, () {
        final json = _stored(_full);
        change(json);
        expect(() => TargetProfile.fromJson(json), throwsFormatException);
      });
    }
  });
}

const _percent = PercentMacros();
