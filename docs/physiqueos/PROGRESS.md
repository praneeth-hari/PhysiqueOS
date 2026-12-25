# Progress

Today → Progress: food, weight, workouts and steps of the last 7, 30 or 90
days, next to as many days before them. The card shows once the last week has
anything to report.

Nothing is stored for it. `ProgressService` reads what the app already keeps
and `ProgressReport` does the arithmetic, so a report always matches the days:

| Part | From |
|---|---|
| Food and goals | upstream's day rows: what was eaten, and the goal the day had |
| By day type | the target snapshots (see [TARGETS.md](TARGETS.md)), so changing the targets later changes no report. A snapshot that no longer explains its day's goal, as after a CSV import, is left out |
| Weight | upstream's weight log: the first and last entry in the period |
| Workouts | finished workouts; personal records as on the workout's page |
| Steps | the best source of each day, never added up |

- Today is left out until it is over; it would pull every average down.
- Averages are over the days that have something: a day without food was not
  logged, which does not mean nothing was eaten. The same goes for steps.
- A day is on target when it is within 10% of its goal, above or below.
- A day follows the user's own start of the day.

## Progress photos

Progress or Gym → Progress photos (`lib/physiqueos/features/photos/`): photos
from the front, the side and the back by month, and two of the same angle side
by side.

- **They stay on the phone.** A photo is a WebP file in the app's private
  folder, one folder for each profile (`photo_files.dart`). It is not encrypted
  by the app; other apps and the gallery cannot see it. Nothing uploads one and
  no AI feature may read one.
- The copy is smaller than the original, with the same proportions, and without
  what the camera wrote into it, such as the place. If it cannot be made,
  nothing is stored: never the original.
- **No path in the log.** Errors of the file system carry one, so they are
  replaced by a `PhotoFailure`.
- A backup has the photos (`physiqueos/progress_photos.json` and the files) only
  if the user turned that on: the file is not protected.
- Sharing a comparison asks first. The shared picture is deleted with the next
  one, and when a photo is deleted.
- Deleting a photo, a profile or all data deletes the files too.
- Lining up a comparison moves the view, never the photo.
- "Move and zoom", before a photo is stored or later, cuts and turns it: only
  the part in the window is kept. "Another photo" puts a new one in its place,
  with the same day and angle. Both count with Save only.
