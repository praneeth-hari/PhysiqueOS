# Workouts

The Gym tab: start an empty workout or one from a routine, tick the sets as they
are done, finish. A running workout is stored on every change, so closing the
app loses nothing; Gym and Today lead back to it.

- Weights are stored in kg, and shown in pounds to someone who weighs
  themselves in pounds.
- Only ticked sets that are not warm-ups count: for volume (weight × reps), the
  number of sets, and personal records.
- Personal records are computed from the workouts, never stored. The one-rep max
  is Epley's estimate, `weight × (1 + reps / 30)`, for sets of at most 12 reps.
- Everything belongs to the profile and is in the backup
  (`physiqueos/workouts.json`).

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

Editing a finished workout, or deleting it, does not touch the activity.

## The same workout from a health app

If upstream has imported an activity that overlaps a counted workout, the
workout's page says so and offers to keep one. Nothing is removed unasked.
Keeping the workout removes the import with upstream's own delete, which also
stops it from being imported again.

## Training day targets

A workout on a day that uses other targets only offers the training ones. It
never changes the day by itself (plan AD-7).
