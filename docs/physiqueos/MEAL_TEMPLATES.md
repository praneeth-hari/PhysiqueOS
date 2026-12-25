# Meal templates

Add → Meal templates. A template is a list of foods logged together: one meal,
which the user puts into any meal of the day, or a whole day with each food in
its own meal. It is made from food that is already logged, on any day.

A template holds a full copy of each food, so editing or deleting a food,
recipe or custom meal later does not change it.

## From a PDF

"Import my plan (PDF)", here and in the Gym tab, reads a training and diet plan
(`features/plan_import`). The file is read on the phone, is not kept, and
nothing in it is logged. Only exercises and meals are taken from it. The user
checks them, and nothing is stored before Save.

- Training days become routines and the planned week; "8–12" is kept as the
  goal of an exercise. An exercise the app does not know is added as the user's
  own, or asked for when its name does not say which muscles it trains.
- Each meal becomes a template, and all of them a whole day. A meal is one
  entry with the calories and macros the plan states (the middle of a range),
  and its amount is in percent. Numbers the plan does not give are never
  estimated: the user enters the calories.
- The plan's times are kept as written (`when`). The Diary lists the plan's day in
  this order, with a button to log each meal.
- "Edit" in the Diary changes a meal for that day only (`EditMealSheet`). The
  plan's text is taken apart into ingredients (`MealIngredients`); what the user
  unticks is taken off the plan's numbers with the offline catalog's values
  (`IngredientValues`), shown as an estimate. An ingredient the catalog does not
  have stays counted, and the sheet says so. Every number can be typed instead.
  A meal the user removes is kept by day (`mealsLeftOut`) and can be put back.
- The plan's daily total can become the target.

The ids are fixed (`pdf-…`), so a second import replaces the first. A scanned
or locked PDF cannot be read, and a layout without training days, `3 × 8–12` or
a calories column may not be found.

## Logging

`LogIntakesUsecase` works inside upstream's tracked-day lock:

1. it creates the day with upstream's own steps, so the day gets the goals (and
   day type) it would get from any first entry;
2. it adds each food with upstream's `AddIntakeUsecase`;
3. it counts the day's totals again from everything logged on it
   (`reconcileDayTracked`), the way upstream's reconciler does.

If a step fails, the foods already written are taken back out. Each visit to a
template has an operation id, and every entry's id is made from it, so a double
tap or a retry never logs a food twice.

Templates belong to the profile and are in the backup
(`physiqueos/meal_templates.json`).

## Meal pictures

Edit on a meal of the Diary can keep a picture of it, from the camera or the
gallery. The newest one shows on that meal, on every day it is listed, and all
of them under "Meal pictures", where its name and day can be changed. They are stored like the progress photos (a
smaller copy without the place, in the app's private storage), and are in the
backup.
