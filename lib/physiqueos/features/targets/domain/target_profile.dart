// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

/// The kind of day a target applies to (plan AD-7).
enum TargetDayType { standard, training, rest }

/// How a day's base calories are set.
sealed class KcalTarget {
  const KcalTarget();

  bool get isValid;

  Map<String, dynamic> toJson();

  static KcalTarget fromJson(Map<String, dynamic> json) =>
      switch (json['mode']) {
        'calculated' => const CalculatedKcal(),
        'fixed' => FixedKcal(_number(json, 'kcal')),
        final mode => throw FormatException('Unknown kcal mode', mode),
      };
}

/// Upstream's calculated goal: energy expenditure, weight goal and the user's
/// kcal adjustment.
class CalculatedKcal extends KcalTarget {
  const CalculatedKcal();

  @override
  bool get isValid => true;

  @override
  Map<String, dynamic> toJson() => {'mode': 'calculated'};

  @override
  bool operator ==(Object other) => other is CalculatedKcal;

  @override
  int get hashCode => (CalculatedKcal).hashCode;
}

/// A calorie target the user typed in. Logged activity still raises it.
class FixedKcal extends KcalTarget {
  /// Wide enough for anyone; only keeps typos and corrupt data out. A low
  /// target is allowed, with upstream's warning.
  static const min = 500.0;
  static const max = 15000.0;

  final double kcal;

  const FixedKcal(this.kcal);

  @override
  bool get isValid => _within(kcal, min, max);

  @override
  Map<String, dynamic> toJson() => {'mode': 'fixed', 'kcal': kcal};

  @override
  bool operator ==(Object other) => other is FixedKcal && other.kcal == kcal;

  @override
  int get hashCode => Object.hash(FixedKcal, kcal);
}

/// How a day's base macros are set.
sealed class MacroTarget {
  static const maxGrams = 2000.0;

  const MacroTarget();

  bool get isValid;

  Map<String, dynamic> toJson();

  static MacroTarget fromJson(Map<String, dynamic> json) =>
      switch (json['mode']) {
        'percent' => const PercentMacros(),
        'grams' => GramMacros(
          carbs: _number(json, 'carbs'),
          fat: _number(json, 'fat'),
          protein: _number(json, 'protein'),
        ),
        'bodyWeight' => BodyWeightMacros(
          proteinPerKg: _number(json, 'proteinPerKg'),
          fat: FatTarget.fromJson(_object(json, 'fat')),
        ),
        final mode => throw FormatException('Unknown macro mode', mode),
      };
}

/// Upstream's split: the percentages saved in Settings, or 60/25/15.
class PercentMacros extends MacroTarget {
  const PercentMacros();

  @override
  bool get isValid => true;

  @override
  Map<String, dynamic> toJson() => {'mode': 'percent'};

  @override
  bool operator ==(Object other) => other is PercentMacros;

  @override
  int get hashCode => (PercentMacros).hashCode;
}

/// Fixed grams of each macro. They need not add up to the calorie target;
/// see `BaseTargets.macroKcal`.
class GramMacros extends MacroTarget {
  final double carbs;
  final double fat;
  final double protein;

  const GramMacros({
    required this.carbs,
    required this.fat,
    required this.protein,
  });

  @override
  bool get isValid => [
    carbs,
    fat,
    protein,
  ].every((grams) => _within(grams, 0, MacroTarget.maxGrams));

  @override
  Map<String, dynamic> toJson() => {
    'mode': 'grams',
    'carbs': carbs,
    'fat': fat,
    'protein': protein,
  };

  @override
  bool operator ==(Object other) =>
      other is GramMacros &&
      other.carbs == carbs &&
      other.fat == fat &&
      other.protein == protein;

  @override
  int get hashCode => Object.hash(GramMacros, carbs, fat, protein);
}

/// Protein per kg of body weight and fat by [fat]; carbs take whatever
/// calories remain.
class BodyWeightMacros extends MacroTarget {
  static const maxProteinPerKg = 6.0;

  final double proteinPerKg;
  final FatTarget fat;

  const BodyWeightMacros({required this.proteinPerKg, required this.fat});

  @override
  bool get isValid => _within(proteinPerKg, 0, maxProteinPerKg) && fat.isValid;

  @override
  Map<String, dynamic> toJson() => {
    'mode': 'bodyWeight',
    'proteinPerKg': proteinPerKg,
    'fat': fat.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      other is BodyWeightMacros &&
      other.proteinPerKg == proteinPerKg &&
      other.fat == fat;

  @override
  int get hashCode => Object.hash(BodyWeightMacros, proteinPerKg, fat);
}

/// The fat half of [BodyWeightMacros].
sealed class FatTarget {
  const FatTarget();

  bool get isValid;

  Map<String, dynamic> toJson();

  static FatTarget fromJson(Map<String, dynamic> json) =>
      switch (json['mode']) {
        'perKg' => FatPerKg(_number(json, 'gramsPerKg')),
        'percent' => FatPercent(_number(json, 'fraction')),
        final mode => throw FormatException('Unknown fat mode', mode),
      };
}

class FatPerKg extends FatTarget {
  static const max = 5.0;

  final double gramsPerKg;

  const FatPerKg(this.gramsPerKg);

  @override
  bool get isValid => _within(gramsPerKg, 0, max);

  @override
  Map<String, dynamic> toJson() => {'mode': 'perKg', 'gramsPerKg': gramsPerKg};

  @override
  bool operator ==(Object other) =>
      other is FatPerKg && other.gramsPerKg == gramsPerKg;

  @override
  int get hashCode => Object.hash(FatPerKg, gramsPerKg);
}

class FatPercent extends FatTarget {
  /// The share of the day's calories, 0 to 1, as upstream stores its split.
  final double fraction;

  const FatPercent(this.fraction);

  @override
  bool get isValid => _within(fraction, 0, 1);

  @override
  Map<String, dynamic> toJson() => {'mode': 'percent', 'fraction': fraction};

  @override
  bool operator ==(Object other) =>
      other is FatPercent && other.fraction == fraction;

  @override
  int get hashCode => Object.hash(FatPercent, fraction);
}

/// The targets of one kind of day.
class DayTargets {
  /// What upstream does without PhysiqueOS.
  static const upstream = DayTargets(
    kcal: CalculatedKcal(),
    macros: PercentMacros(),
  );

  final KcalTarget kcal;
  final MacroTarget macros;

  const DayTargets({required this.kcal, required this.macros});

  factory DayTargets.fromJson(Map<String, dynamic> json) => DayTargets(
    kcal: KcalTarget.fromJson(_object(json, 'kcal')),
    macros: MacroTarget.fromJson(_object(json, 'macros')),
  );

  bool get isValid => kcal.isValid && macros.isValid;

  Map<String, dynamic> toJson() => {
    'kcal': kcal.toJson(),
    'macros': macros.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      other is DayTargets && other.kcal == kcal && other.macros == macros;

  @override
  int get hashCode => Object.hash(kcal, macros);
}

/// One user profile's targets: a standard day, optional training and rest
/// days, and which weekdays are which.
class TargetProfile {
  /// Bumped only for a change an older build would misread.
  static const formatVersion = 1;

  final DayTargets standard;

  /// Null means "the same as [standard]".
  final DayTargets? training;
  final DayTargets? rest;

  /// Day type by [DateTime.weekday] (1 is Monday). A weekday that is absent
  /// is a standard day.
  final Map<int, TargetDayType> schedule;

  const TargetProfile({
    this.standard = DayTargets.upstream,
    this.training,
    this.rest,
    this.schedule = const {},
  });

  /// Reads what [toJson] wrote. Throws a [FormatException] for anything else,
  /// a value out of range included, so a damaged profile never sets a goal.
  factory TargetProfile.fromJson(Map<String, dynamic> json) {
    if (json['version'] != formatVersion) {
      throw FormatException('Unknown target version', json['version']);
    }
    DayTargets? optional(String key) =>
        json[key] == null ? null : DayTargets.fromJson(_object(json, key));
    final profile = TargetProfile(
      standard: DayTargets.fromJson(_object(json, 'standard')),
      training: optional('training'),
      rest: optional('rest'),
      schedule: {
        for (final MapEntry(:key, :value) in _object(json, 'schedule').entries)
          int.parse(key): _dayType(value),
      },
    );
    if (!profile.isValid) {
      throw FormatException('Target out of range', json);
    }
    return profile;
  }

  bool get isValid =>
      [standard, ?training, ?rest].every((day) => day.isValid) &&
      schedule.keys.every(
        (weekday) => weekday >= DateTime.monday && weekday <= DateTime.sunday,
      );

  /// True when every day is upstream's own goal, so nothing is replaced.
  bool get followsUpstream =>
      [standard, ?training, ?rest].every((day) => day == DayTargets.upstream);

  /// The day type the weekly schedule gives [day]. An explicit mark on the
  /// day takes precedence; the caller applies it.
  TargetDayType scheduledTypeOf(DateTime day) =>
      schedule[day.weekday] ?? TargetDayType.standard;

  DayTargets targetsFor(TargetDayType type) => switch (type) {
    TargetDayType.standard => standard,
    TargetDayType.training => training ?? standard,
    TargetDayType.rest => rest ?? standard,
  };

  Map<String, dynamic> toJson() => {
    'version': formatVersion,
    'standard': standard.toJson(),
    'training': ?training?.toJson(),
    'rest': ?rest?.toJson(),
    'schedule': {
      for (final MapEntry(:key, :value) in schedule.entries) '$key': value.name,
    },
  };
}

bool _within(double value, double min, double max) =>
    value.isFinite && value >= min && value <= max;

double _number(Map<String, dynamic> json, String key) => switch (json[key]) {
  final num value => value.toDouble(),
  final value => throw FormatException('$key is not a number', value),
};

Map<String, dynamic> _object(Map<String, dynamic> json, String key) =>
    switch (json[key]) {
      final Map<String, dynamic> value => value,
      final value => throw FormatException('$key is not an object', value),
    };

TargetDayType _dayType(Object? name) => TargetDayType.values.firstWhere(
  (type) => type.name == name,
  orElse: () => throw FormatException('Unknown day type', name),
);
