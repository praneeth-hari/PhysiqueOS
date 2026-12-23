// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

/// The built-in exercises done with a long bar and plates.
const builtInBarbellIds = {
  'bench-press',
  'incline-bench-press',
  'deadlift',
  'barbell-row',
  'back-squat',
  'front-squat',
  'romanian-deadlift',
  'hip-thrust',
  'overhead-press',
};

/// A bar and the plates of a usual gym, in one unit.
enum Barbell {
  kg(20, [20, 15, 10, 5, 2.5, 1.25]),
  lb(45, [45, 35, 25, 10, 5, 2.5]);

  const Barbell(this.bar, this.plates);

  final double bar;
  final List<double> plates;

  /// What goes on each side for [total], the heaviest first. Null when no
  /// plates make it.
  List<double>? eachSide(double total) {
    var left = (total - bar) / 2;
    if (left < -0.01) return null;
    final side = <double>[];
    for (final plate in plates) {
      while (left >= plate - 0.01) {
        side.add(plate);
        left -= plate;
      }
    }
    return left > 0.01 ? null : side;
  }
}
