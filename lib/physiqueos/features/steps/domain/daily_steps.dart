// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

/// Where a day's steps come from, best first.
enum StepSource { manual, healthConnect, sensor }

/// One day's steps, from every source that has any. They are never added up:
/// each counts the same walking (plan AD-10).
class DailySteps {
  static const max = 200000;

  final int? manual;
  final int? healthConnect;

  /// What the phone's sensor saw, which is rarely the whole day.
  final int? sensor;

  const DailySteps({this.manual, this.healthConnect, this.sensor});

  factory DailySteps.fromJson(Map<String, dynamic> json) {
    int? steps(StepSource source) {
      final value = json[source.name];
      if (value == null) return null;
      if (value is! int || value < 0 || value > max) {
        throw FormatException('Not a number of steps', value);
      }
      return value;
    }

    return DailySteps(
      manual: steps(StepSource.manual),
      healthConnect: steps(StepSource.healthConnect),
      sensor: steps(StepSource.sensor),
    );
  }

  Map<String, dynamic> toJson() => {
    for (final source in StepSource.values) source.name: ?of(source),
  };

  int? of(StepSource source) => switch (source) {
    StepSource.manual => manual,
    StepSource.healthConnect => healthConnect,
    StepSource.sensor => sensor,
  };

  /// The best source that has any.
  StepSource? get source =>
      StepSource.values.where((source) => of(source) != null).firstOrNull;

  int? get steps => source == null ? null : of(source!);

  DailySteps withSource(StepSource source, int? steps) {
    final value = steps?.clamp(0, max);
    return DailySteps(
      manual: source == StepSource.manual ? value : manual,
      healthConnect: source == StepSource.healthConnect ? value : healthConnect,
      sensor: source == StepSource.sensor ? value : sensor,
    );
  }
}

/// A reading of the phone's step counter, which counts from the last restart.
class SensorReading {
  /// A longer gap would put several days' steps on one day.
  static const maxGap = Duration(hours: 24);

  final int count;
  final DateTime at;

  const SensorReading(this.count, this.at);

  factory SensorReading.fromJson(Map<String, dynamic> json) => SensorReading(
    json['count'] as int,
    DateTime.fromMillisecondsSinceEpoch(json['at'] as int),
  );

  Map<String, dynamic> toJson() => {
    'count': count,
    'at': at.millisecondsSinceEpoch,
  };

  /// The steps between [earlier] and this. None where it cannot be told on
  /// which day they were taken. After a restart, the ones since then.
  int stepsSince(SensorReading earlier) {
    final gap = at.difference(earlier.at);
    if (gap.isNegative || gap > maxGap) return 0;
    return count >= earlier.count ? count - earlier.count : count;
  }
}
