# Hive type IDs

Upstream OpenNutriTracker uses type IDs **0–23**. hive_ce allows IDs up to
**223**. PhysiqueOS takes **200–223** and leaves everything below 200 to
upstream, so upstream can keep adding types without a collision (plan AD-5).
Enums are stored as `String` fields and need no IDs.

`tool/physiqueos/ci_checks.dart` reads every `@HiveType(typeId: …)` in `lib/`
and fails when:

- two types share an ID;
- a type under `lib/physiqueos/` uses an ID outside 200–223;
- an upstream type (anywhere else in `lib/`) uses an ID of 200 or more;
- a PhysiqueOS ID is not in the table below.

An ID is never reused, even after its type is deleted: old boxes on users'
phones may still hold records written with it. Add a row before declaring a
type, and keep removed types in the table as `retired`.

No Hive types are declared so far: the PhysiqueOS store keeps JSON strings
(`Box<String>`), which need no adapter. Every milestone so far stores its data
that way.

| ID | Type | Status | Milestone |
|---|---|---|---|
| 200 | TargetProfile | unused (stored as JSON) | M3 |
| 201 | DayTargetProfile | unused (stored as JSON) | M3 |
| 202 | TargetSnapshot | unused (stored as JSON) | M3 |
| 203 | DietProfile | unused (stored as JSON) | M5 |
| 204 | DietOverride | unused (stored as JSON) | M5 |
| 205 | OffDietInfoCache | unused (stored as JSON) | M5 |
| 206 | MealTemplate | unused (stored as JSON) | M6 |
| 207 | TemplateItem | unused (stored as JSON) | M6 |
| 208 | DayTemplate | unused (stored as JSON) | M6 |
| 209 | Exercise | unused (stored as JSON) | M7a |
| 210 | Routine | unused (stored as JSON) | M7a |
| 211 | RoutineExercise | unused (stored as JSON) | M7a |
| 212 | WorkoutSession | unused (stored as JSON) | M7a |
| 213 | WorkoutSet | unused (stored as JSON) | M7a |
| 214 | PersonalRecord | unused (computed, never stored) | M7a |
| 215 | DailySteps | unused (stored as JSON) | M7b |
| 216 | DailyFitnessSummary | unused (never stored) | M7b |
| 217–223 | — | unallocated | — |
