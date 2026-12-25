# Workouts

The Gym tab: start an empty workout or one from a routine, tick the sets as they
are done, finish. A running workout is stored on every change, so closing the
app loses nothing; Gym and Today lead back to it.

- Weights are stored in kg, and shown in pounds to someone who weighs
  themselves in pounds.
- A running workout (`live_workout.dart`) shows one set at a time: wheels for the
  weight and the reps, a bar to slide or tap when the set is done, and a rest
  timer (90 seconds, changed in steps of 15 until the app is closed; it only
  runs on this screen). All sets stay below it as a list to type in. The wheels
  start on the set's own values, then on those just lifted, then on the last
  workout's. The plates are drawn for barbell exercises only (`barbell.dart`),
  for a bar of 20 kg or 45 lb.
- The Gym tab shows the week a day at a time. The muscles that shine are the main
  ones of the day's exercises, with the number of their sets.
  Of the routines only that day's is listed below it; one row shows the others.
- Only ticked sets that are not warm-ups count: for volume (weight × reps), the
  number of sets, and personal records.
- Personal records are computed from the workouts, never stored. The one-rep max
  is Epley's estimate, `weight × (1 + reps / 30)`, for sets of at most 12 reps.
- Gym → Personal records lists every record by month; an exercise's page charts
  its best of each workout. A record only counts against the same exercise, so
  another kind of equipment never beats it. More than 12 reps are compared at
  the same weight.
- Everything belongs to the profile and is in the backup
  (`physiqueos/workouts.json`).

## Exercises, pictures and plans

The app has 47 built-in exercises. `builtInExercises` is append-only, because
stored workouts refer to the ids. A build can also bundle the free tier of
[RepDB](https://repdb.co): 708 exercises with instructions and pictures of the
start and the end of the movement.

**RepDB's data is not in this repository, and must not be committed.** Its
[licence](https://github.com/RepDB/exercise-dataset/blob/main/LICENSE-DATA.md)
allows use inside an app, with a visible credit, and forbids publishing it as a
data set or feeding the pictures to a generative AI. Before building an app to
use or publish:

```bash
dart run tool/physiqueos/exercises/fetch_exercises.dart
```

It downloads the pinned release, compares it with a checksum and writes to
`assets/physiqueos/exercises/`, where git ignores it. Without it, as on CI, the
app has the built-in exercises, without pictures; everything else works.

- `builtInLibraryIds` says which of RepDB's exercises a built-in one is.
  The others get the id `repdb-<id>`. A workout keeps its own copy of name,
  muscle and kind, so it reads right in a build without the library.
- The credit is on every exercise's page.
- **Our own pictures** go into the same folder and are committed:
  `own-<exercise id>-start.webp` and `-end.webp`, square, 512 pixels. They
  replace RepDB's. `overhead-press` still needs them.
- Before publishing: ask support@repdb.co whether bundling the pictures in a
  GPL-3.0 app is all right with them.

The ready-made plans (`workout_plan.dart`) are our own and use built-in
exercises only. The Gym tab starts with one split for each level, the usual
choice of training guides: full body for beginners (3 days a week), upper and
lower body for intermediates (4), push, pull, legs for advanced lifters (6). A
study review found no real difference between splits when the weekly sets are
the same ([Ramos-Campo et al. 2024](https://pubmed.ncbi.nlm.nih.gov/38595233/)),
so the level mainly decides how much work there is. A plan without equipment is
further down.

A plan's workout starts with one tap. Adding a plan makes ordinary routines with fixed ids, so adding it
again brings back a deleted routine and leaves a changed one alone.

## The muscle map

Gym → Muscle map colors a body, front and back, by how long ago each muscle was
trained. The body is two pictures made for this app with Google Gemini
(`assets/physiqueos/body/`), a mannequin, not a real person.
`body_figure.dart` says where each muscle is on them; a new picture needs new
outlines.

| Status | Rule (`muscle_recovery.dart`) |
|---|---|
| Recently trained | the last workout ended less than 24 hours ago |
| Training again soon | until 48 hours, or 72 after 8 or more sets for the muscle |
| Potentially recovered | after that |
| Not enough data | no workout with a full set for the muscle |

These are rules of thumb about time. They measure nothing, and the screens say
so; keep it that way.

A set counts half for a muscle that only helps. `muscle.dart` says what the
built-in exercises train, and RepDB's data says it for its own: a pack fetched
before the map existed has no muscles, so fetch it again. For their own
exercises the user chooses the muscles; the answer is in the backup with the
workouts. An exercise without an answer is listed under the map and not counted.

## The planned week

Gym → Your week. The user picks training days and what they do in turn, a
ready-made plan or their own routines (`training_plan.dart`). A workout is
missed when its day has passed and it was not done on any day of that week;
another workout on the day counts too. A week that is over is not looked at
again.

After a missed one, `week_planner.dart` looks at every way to fit the rest of
the week into the days left, and suggests the one that keeps the most workouts
and moves the fewest:

- one workout a day, with its own sets. **A missed workout is never added on
  top of another.**
- no more training days in a row than the plan has.
- 48 hours between workouts for a muscle, 72 after 8 or more sets, as on the
  muscle map, also towards the next week.

If nothing fits, it says to leave the workout out. **Nothing moves until the
user accepts**; they can keep their week instead, and go back. An accepted week
is stored for that week only. A workout stores the routine it was started from;
older ones are matched by name.

## In the diary

A finished workout can count as an activity, so upstream's goal for the day goes
up as it does for any activity (plan AD-9). The energy is upstream's own MET
formula, for resistance training (`02050`), or its vigorous form (`02055`) from
an effort of 8 of 10. `WorkoutActivityLinker` writes it at most once:

| Link | Meaning |
|---|---|
| none | not to be counted |
| pending | to be counted; not written yet, or the app closed before that was noted |
| linked | in the diary |
| unlinked by the user | the activity was removed there; never written again |

The activity's id is made from the workout's. The linker looks for it and writes
it inside one region of upstream's tracked-day lock, over all stored activities,
so an entry the user moved or changed is still found. It catches up at startup,
on resume, after a profile switch and after an import. `externalId` stays
null: upstream takes that field to mean "imported from a health store".

Correcting a finished workout corrects its activity too: the day, the minutes
and the energy. One the user removed or changed by hand stays as it is.
Deleting a workout asks whether the activity goes with it.

## The same workout from a health app

If upstream has imported an activity that overlaps a counted workout, the
workout's page says so and offers to keep one. Nothing is removed unasked.
Keeping the workout removes the import with upstream's own delete, which also
stops it from being imported again.

## Training day targets

A workout on a day that uses other targets only offers the training ones. It
never changes the day by itself (plan AD-7).
