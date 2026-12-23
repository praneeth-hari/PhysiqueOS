// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:collection/collection.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/physiqueos/features/plan_import/domain/page_text.dart';

/// An exercise as the plan has it.
class PlanLift {
  /// Without its number and its remarks in brackets.
  final String name;
  final int sets;

  /// Repetitions, or seconds. Null when the plan gives none, as for "AMRAP".
  final int? from;
  final int? to;
  final bool isTimed;
  final bool isBodyweight;

  const PlanLift({
    required this.name,
    required this.sets,
    this.from,
    this.to,
    this.isTimed = false,
    this.isBodyweight = false,
  });
}

class PlanWorkout {
  /// 1 is Monday.
  final int weekday;

  /// "Chest + Triceps". May be empty.
  final String focus;
  final List<PlanLift> lifts;

  /// The day's total in the plan, to check what was read against.
  final int? statedSets;

  const PlanWorkout({
    required this.weekday,
    required this.focus,
    required this.lifts,
    this.statedSets,
  });

  bool get addsUp =>
      statedSets == null || lifts.map((l) => l.sets).sum == statedSets;
}

/// Calories and grams the plan states. Null where it states none.
class PlanNumbers {
  final double? kcal;
  final double? protein;
  final double? carbs;
  final double? fat;

  const PlanNumbers({this.kcal, this.protein, this.carbs, this.fat});

  bool get isEmpty =>
      kcal == null && protein == null && carbs == null && fat == null;
}

class PlanMeal {
  /// As in the plan: "9:00 am", or "Breakfast".
  final String when;
  final IntakeTypeEntity type;
  final String food;
  final PlanNumbers numbers;

  const PlanMeal({
    required this.when,
    required this.type,
    required this.food,
    required this.numbers,
  });
}

/// The workouts and the food of a plan, and nothing else that is in the file:
/// notes, medicine and the like are not even kept in memory.
class PlanContent {
  final List<PlanWorkout> workouts;
  final List<PlanMeal> meals;

  /// The plan's own total for a day.
  final PlanNumbers? daily;

  const PlanContent({
    this.workouts = const [],
    this.meals = const [],
    this.daily,
  });

  bool get isEmpty => workouts.isEmpty && meals.isEmpty;
}

PlanContent readPlan(List<TextLine> lines) {
  final (:meals, :daily) = _mealTables(lines);
  return PlanContent(
    workouts: _workouts(lines),
    meals: meals.isEmpty ? _mealLines(lines) : meals,
    daily: daily,
  );
}

/// "4 × 8–12" as "4 x 8-12".
String _plain(String text) => text
    .replaceAll(RegExp('[\u2010-\u2015\u2212]'), '-')
    .replaceAll(RegExp('[×✕✖╳]'), 'x');

// Workouts.

final _weekday = RegExp(
  r'^(mon|tue|tues|wed|wednes|thu|thur|thurs|fri|sat|satur|sun)(?:day)?\b'
  r'[\s:.,|(\-]*',
  caseSensitive: false,
);
final _dayNumber = RegExp(
  r'^day\s*([1-7])\b[\s:.,|(\-]*',
  caseSensitive: false,
);
final _marker = RegExp(r'^(?:\d{1,2}\s*[.)]\s*|[•●◦▪*\-]\s+)');
final _lift = RegExp(
  r'^(.*?[a-z)].*?)[\s:,\-(]+(\d{1,2})\s*(?:x|sets?\s*(?:of|x)?)\s*'
  r'(?:(\d{1,3})(?:\s*(?:-|to)\s*(\d{1,3}))?\s*(sec|s\b|min)?|amrap|max|failure)',
  caseSensitive: false,
);
final _count = RegExp(
  r'^(\d{1,3})(?:\s*(?:-|to)\s*(\d{1,3}))?\s*(sec|s\b|min)?',
  caseSensitive: false,
);
final _bodyweight = RegExp(r'no equipment|body\s?weight', caseSensitive: false);

const _weekdays = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];

/// The weekday [text] starts with, and what follows it.
({int weekday, String rest})? _dayOf(String text) {
  if (_weekday.firstMatch(text) case final match?) {
    final name = match[1]!.toLowerCase().substring(0, 3);
    return (
      weekday: _weekdays.indexOf(name) + 1,
      rest: text.substring(match.end),
    );
  }
  if (_dayNumber.firstMatch(text) case final match?) {
    return (weekday: int.parse(match[1]!), rest: text.substring(match.end));
  }
  return null;
}

PlanLift? _makeLift(
  String raw,
  String sets,
  String? from,
  String? to,
  String? unit,
) {
  final name = raw
      .replaceFirst(_marker, '')
      .replaceAll(RegExp(r'\([^)]*\)?'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .replaceAll(RegExp(r'^[\s:;,.\-|]+|[\s:;,\-|]+$'), '');
  final count = int.parse(sets);
  if (count < 1 || count > 20 || !RegExp('[A-Za-z]{2}').hasMatch(name)) {
    return null;
  }
  final factor = unit?.toLowerCase() == 'min' ? 60 : 1;
  final low = from == null ? null : int.parse(from) * factor;
  final high = to == null ? low : int.parse(to) * factor;
  if (low != null && (low < 1 || high! < low)) return null;
  return PlanLift(
    name: name,
    sets: count,
    from: low,
    to: high,
    isTimed: unit != null,
    isBodyweight: _bodyweight.hasMatch(raw),
  );
}

PlanLift? _liftOf(String text) {
  final match = _lift.firstMatch(_plain(text).replaceFirst(_marker, ''));
  return match == null
      ? null
      : _makeLift(match[1]!, match[2]!, match[3], match[4], match[5]);
}

class _Day {
  final int weekday;
  final double left;
  final focus = <String>[];
  final lifts = <PlanLift>[];
  int? statedSets;

  /// Where the text beside the exercises last was.
  double y;

  _Day(this.weekday, this.left, this.y);
}

List<PlanWorkout> _workouts(List<TextLine> lines) {
  final days = <_Day>[];
  _Day? day;

  // An exercise whose numbers are on the next line of its cell.
  ({String text, double left})? open;

  // Sets and repetitions in columns of their own.
  ({TextCell name, TextCell sets, TextCell reps})? columns;

  for (final line in lines) {
    final cells = _joinMarkers(line.cells);
    final sets = cells.firstWhereOrNull((c) => _isWord(c, r'(no\. of )?sets'));
    final reps = cells.firstWhereOrNull((c) => _isWord(c, r'reps.*|time'));
    if (sets != null && reps != null) {
      final name = cells.firstWhereOrNull(
        (c) => _isWord(c, r'(exercises?|movements?|workouts?)( name)?'),
      );
      columns = name == null ? null : (name: name, sets: sets, reps: reps);
      continue;
    }
    if (columns case final titles? when day != null || cells.length > 2) {
      TextCell? under(TextCell title) => cells.firstWhereOrNull(
        (cell) =>
            _columnOf(cell, [titles.name, titles.sets, titles.reps]) == title,
      );
      final count = _count.firstMatch(_plain(under(titles.reps)?.text ?? ''));
      final number = under(titles.sets)?.text ?? '';
      final dayCell = _dayOf(cells.first.text);
      if (dayCell != null) {
        days.add(day = _Day(dayCell.weekday, cells.first.left, line.y));
        if (dayCell.rest.isNotEmpty) day.focus.add(dayCell.rest);
      }
      final name = cells.lastWhereOrNull(
        (cell) =>
            _columnOf(cell, [titles.name, titles.sets, titles.reps]) ==
                titles.name &&
            (dayCell == null || cell != cells.first),
      );
      if (day != null &&
          name != null &&
          count != null &&
          RegExp(r'^\d{1,2}$').hasMatch(number)) {
        if (_makeLift(_plain(name.text), number, count[1], count[2], count[3])
            case final lift?) {
          day.lifts.add(lift);
          continue;
        }
      }
      if (dayCell != null) continue;
    }

    for (final (index, cell) in cells.indexed) {
      if (_dayOf(cell.text) case final found? when _liftOf(cell.text) == null) {
        days.add(day = _Day(found.weekday, cell.left, line.y));
        if (found.rest.trim().isNotEmpty) day.focus.add(found.rest.trim());
        if (cells.length > 1 && index < cells.length - 1) {
          day.statedSets = int.tryParse(cells.last.text);
        }
        open = null;
        continue;
      }
      if (day == null) continue;
      final before = open;
      final lift =
          before != null &&
              !_marker.hasMatch(cell.text) &&
              (cell.left - before.left).abs() < line.size * 3
          ? _liftOf('${before.text} ${cell.text}')
          : _liftOf(cell.text);
      if (lift != null) {
        day.lifts.add(lift);
        open = null;
      } else if (_marker.hasMatch(cell.text)) {
        open = (text: cell.text, left: cell.left);
      } else if ((cell.left - day.left).abs() < line.size &&
          line.y > day.y &&
          line.y - day.y < line.size * 2.2 &&
          !(day.lifts.isEmpty && cells.length == 1 && day.focus.isNotEmpty)) {
        day.focus.add(cell.text);
        day.y = line.y;
      }
    }
  }

  return [
    for (final MapEntry(key: weekday, :value) in groupBy(
      days,
      (day) => day.weekday,
    ).entries.sortedBy((e) => e.key))
      // A weekday may also head a column of meals: the most exercises count.
      if (maxBy(value, (day) => day.lifts.length)! case final day
          when day.lifts.isNotEmpty)
        PlanWorkout(
          weekday: weekday,
          focus: day.focus
              .join(' ')
              .replaceAll(RegExp(r'^[\s\-–—:|(]+|[\s\-–—:|)]+$'), ''),
          lifts: day.lifts,
          statedSets: day.statedSets,
        ),
  ];
}

bool _isWord(TextCell cell, String pattern) =>
    RegExp('^(?:$pattern)\$', caseSensitive: false).hasMatch(cell.text.trim());

/// "1." and "Squat" as "1. Squat", where a list keeps them apart.
List<TextCell> _joinMarkers(List<TextCell> cells) {
  final joined = <TextCell>[];
  for (final cell in cells) {
    if (joined.lastOrNull case final last?
        when RegExp(r'^(\d{1,2}[.)]|[•●◦▪])$').hasMatch(last.text)) {
      joined.last = TextCell(
        '${last.text} ${cell.text}',
        last.left,
        cell.right,
      );
    } else {
      joined.add(cell);
    }
  }
  return joined;
}

/// The title [cell] stands under, whichever way the column is aligned.
TextCell _columnOf(TextCell cell, List<TextCell> titles) => minBy(
  titles,
  (title) => [
    (cell.left - title.left).abs(),
    (cell.center - title.center).abs(),
    (cell.right - title.right).abs(),
  ].min,
)!;

// Food.

typedef _MealColumns = ({
  List<TextCell> all,
  List<TextCell> words,
  TextCell kcal,
  TextCell? protein,
  TextCell? carbs,
  TextCell? fat,
});

const _unit = r'(\s*\(?(g|gm|grams|kcal)\)?)?';

_MealColumns? _mealColumns(List<TextCell> cells) {
  TextCell? titled(String pattern) =>
      cells.firstWhereOrNull((cell) => _isWord(cell, '$pattern$_unit'));
  final kcal = titled(r'(total )?(kcal|cals?|calories|energy)');
  if (kcal == null) return null;
  final protein = titled('protein|pro|p');
  final carbs = titled('carbs?|carbohydrates?|c');
  final fat = titled('fats?|f');
  final others = titled('fib(re|er)|sugars?');
  final words = [
    for (final cell in cells)
      if (![kcal, protein, carbs, fat, others].contains(cell)) cell,
  ];
  return words.isEmpty
      ? null
      : (
          all: cells,
          words: words,
          kcal: kcal,
          protein: protein,
          carbs: carbs,
          fat: fat,
        );
}

({List<PlanMeal> meals, PlanNumbers? daily}) _mealTables(List<TextLine> lines) {
  final meals = <PlanMeal>[];
  PlanNumbers? daily;
  _MealColumns? columns;
  Map<TextCell, String>? row;
  TextLine? last;

  void endRow() {
    final titles = columns;
    final written = row;
    row = null;
    if (titles == null || written == null) return;
    double? number(TextCell? title) => _numberIn(written[title] ?? '');
    final numbers = PlanNumbers(
      kcal: number(titles.kcal),
      protein: number(titles.protein),
      carbs: number(titles.carbs),
      fat: number(titles.fat),
    );
    // Sleep, medicine, a walk: no food.
    if (numbers.isEmpty) return;
    final words = [for (final title in titles.words) written[title] ?? ''];
    if (RegExp(r'\btotals?\b', caseSensitive: false).hasMatch(words.first)) {
      daily ??= numbers;
      return;
    }
    final food = _foodOf(
      (words.length > 1 ? words.skip(1) : words)
          .where((text) => text.isNotEmpty)
          .join(', '),
    );
    if (food.isEmpty) return;
    final when = words.length > 1 ? words.first : '';
    meals.add(
      PlanMeal(
        when: when,
        type: _typeOf('$when $food', when),
        food: food,
        numbers: numbers,
      ),
    );
  }

  for (final line in lines) {
    if (_mealColumns(line.cells) case final titles?) {
      endRow();
      columns = titles;
      last = line;
      continue;
    }
    final titles = columns;
    if (titles == null) continue;
    final cells = <TextCell, String>{};
    for (final cell in line.cells) {
      cells.update(
        _columnOf(cell, titles.all),
        (text) => '$text ${cell.text}',
        ifAbsent: () => cell.text,
      );
    }
    final hasNumber = [
      titles.kcal,
      titles.protein,
      titles.carbs,
      titles.fat,
    ].any(cells.containsKey);
    if (cells.containsKey(titles.words.first) && hasNumber) {
      endRow();
      row = cells;
    } else if (row != null &&
        line.page == last!.page &&
        line.y - last.y < line.size * 1.9) {
      for (final MapEntry(key: title, value: text) in cells.entries) {
        row!.update(
          title,
          (before) => _joinLines(before, text),
          ifAbsent: () => text,
        );
      }
    } else {
      // Below the table.
      endRow();
      columns = null;
    }
    last = line;
  }
  endRow();
  return (meals: meals, daily: daily);
}

String _joinLines(String before, String next) =>
    RegExp(r'[A-Za-z]-$').hasMatch(before) ? '$before$next' : '$before $next';

/// The middle of "~815–825".
double? _numberIn(String text) {
  final match = RegExp(
    r'(\d+(?:\.\d+)?)(?:\s*-\s*(\d+(?:\.\d+)?))?',
  ).firstMatch(_plain(text).replaceAll(RegExp(r',(?=\d{3}\b)'), ''));
  if (match == null) return null;
  final low = double.parse(match[1]!);
  final high = double.tryParse(match[2] ?? '') ?? low;
  return high < low ? low : (low + high) / 2;
}

/// Without the remarks in brackets, unless they give an amount.
String _foodOf(String text) => text
    .replaceAllMapped(
      RegExp(r'\s*\(([^()]*)\)'),
      (match) =>
          RegExp(
            r'\d\s*(g|gm|kg|ml|l|tsp|tbsp|cups?|oz)\b',
            caseSensitive: false,
          ).hasMatch(match[1]!)
          ? match[0]!
          : '',
    )
    .replaceAll(RegExp(r'\s+(?=[,.;])'), '')
    .replaceAll(RegExp(r'^[\s:;,\-–]+|[\s.;,]+$'), '');

final _clock = RegExp(
  r'(\d{1,2})(?:[:.](\d{2}))?\s*(am|pm|a\.m\.|p\.m\.)?',
  caseSensitive: false,
);

IntakeTypeEntity _typeOf(String text, String when) {
  final said = text.toLowerCase();
  if (said.contains('breakfast')) return IntakeTypeEntity.breakfast;
  if (said.contains('lunch')) return IntakeTypeEntity.lunch;
  if (said.contains('dinner') || said.contains('supper')) {
    return IntakeTypeEntity.dinner;
  }
  if (said.contains('snack')) return IntakeTypeEntity.snack;
  final clock = _clock.firstMatch(when);
  if (clock == null || clock[2] == null && clock[3] == null) {
    return IntakeTypeEntity.snack;
  }
  // The end of "5:15–6:45 am" says which half of the day it is.
  final afternoon = RegExp(
    r'p\.?m',
    caseSensitive: false,
  ).hasMatch(clock[3] ?? when);
  var hour = int.parse(clock[1]!) % (clock[3] == null && !afternoon ? 24 : 12);
  if (afternoon) hour += 12;
  final minutes = hour * 60 + int.parse(clock[2] ?? '0');
  return switch (minutes) {
    >= 4 * 60 && < 10 * 60 + 30 => IntakeTypeEntity.breakfast,
    >= 12 * 60 && < 15 * 60 => IntakeTypeEntity.lunch,
    >= 18 * 60 + 30 && < 21 * 60 + 30 => IntakeTypeEntity.dinner,
    _ => IntakeTypeEntity.snack,
  };
}

final _mealName = RegExp(
  r'^(?:meal \d|early morning|mid[\s\-]?morning|breakfast|brunch|lunch|'
  r'(?:evening |morning |afternoon )?snacks?|dinner|supper|'
  r'pre[\s\-]?workout|post[\s\-]?workout)\b(?:\s*\([^)]*\))?\s*[:\-]\s*',
  caseSensitive: false,
);

/// "Lunch: rice, dal, curd", where there is no table with calories.
List<PlanMeal> _mealLines(List<TextLine> lines) {
  final meals = <PlanMeal>[];
  for (final line in lines) {
    for (final cell in line.cells) {
      final text = _plain(cell.text).replaceFirst(_marker, '');
      final match = _mealName.firstMatch(text);
      if (match == null) continue;
      final kcal = RegExp(
        r'[(~\s\-]*(\d[\d,]*(?:\s*-\s*\d[\d,]*)?)\s*(?:kcal|cal(?:ories)?)\b\)?',
        caseSensitive: false,
      ).firstMatch(text);
      final food = _foodOf(
        text.substring(match.end).replaceFirst(kcal?[0] ?? '\u0000', ''),
      );
      if (food.isEmpty) continue;
      final when = match[0]!.replaceAll(RegExp(r'[\s:\-]+$'), '');
      meals.add(
        PlanMeal(
          when: when,
          type: _typeOf(when, when),
          food: food,
          numbers: PlanNumbers(kcal: kcal == null ? null : _numberIn(kcal[1]!)),
        ),
      );
    }
  }
  return meals;
}
