# Targets

The user's own calories and macros (plan AD-7). Off until they save something
in Settings > Goals > Targets; until then every goal is upstream's.

## Setting them

- **Calories:** upstream's calculation, or a fixed number.
- **Macros:** the percentages from Settings, grams, or protein per kg of body
  weight with fat per kg or as a share of the calories, and carbs from what is
  left.
- **Day types:** standard, and optionally training and rest with targets of
  their own. The weekly plan says which weekday is which.

The app warns about low calories and macros that do not fit. It never refuses
them and never recommends values.

## Which goals a day gets

A day's goals are set when something is first logged on it, and a snapshot
records what they started from. After that:

| What happens | What changes |
|---|---|
| Targets, a goal setting or the profile is changed | today; the day keeps its type |
| The weekly plan is changed | days that have not started yet |
| The user picks a day type for today on Home | today |
| The user picks a day type for a day in Targets > Change a day | that day only |
| Activity is logged or imported | that day's goal, by the energy burned; never its type |

A day's type is, in this order: the one it was created with, the one the user
picked before anything was logged, the weekly plan's.

Picking a type writes that day's goals from the targets, settings and weight
**as they are now**, plus the activity logged on the day. It does not depend on
what the day had before.

## Days that do not use the targets

Upstream sometimes creates a day by itself: a meal copied from another
profile, an import, a day from before the targets were turned on. Such a day
keeps the goal it was given ("Not from your targets") until the user picks a
type for it. Days from before PhysiqueOS was first run are never changed and
are not listed.

## Known limits

- **Activity macros are always split 60/25/15** (carbs, fat, protein), whatever
  the macro setting. Upstream does this in many places (plan R2); the Targets
  screen says so.
- Change a day lists the 90 most recent days.
- A CSV import brings goals but no targets, so the days it replaces show as
  "Not from your targets".
- Logging a workout does not suggest a training day yet.
- The screens are in English only.
