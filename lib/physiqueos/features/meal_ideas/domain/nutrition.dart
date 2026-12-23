// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

/// Energy in kcal and the macros in grams: a goal, or what was eaten.
class Nutrition {
  final double kcal;
  final double protein;
  final double carbs;
  final double fat;

  const Nutrition({
    required this.kcal,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  static const zero = Nutrition(kcal: 0, protein: 0, carbs: 0, fat: 0);

  Nutrition operator +(Nutrition other) => Nutrition(
    kcal: kcal + other.kcal,
    protein: protein + other.protein,
    carbs: carbs + other.carbs,
    fat: fat + other.fat,
  );

  Nutrition operator -(Nutrition other) => this + other * -1;

  Nutrition operator *(double factor) => Nutrition(
    kcal: kcal * factor,
    protein: protein * factor,
    carbs: carbs * factor,
    fat: fat * factor,
  );
}

/// A day's goal and what was eaten on it. [left] is negative once more was
/// eaten.
class DayNutrition {
  final Nutrition goal;
  final Nutrition eaten;

  const DayNutrition({required this.goal, required this.eaten});

  Nutrition get left => goal - eaten;
}
