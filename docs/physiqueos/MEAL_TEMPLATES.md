# Meal templates

Add → Meal templates. A template is a list of foods logged together: one meal,
which the user puts into any meal of the day, or a whole day with each food in
its own meal. It is made from food that is already logged, on any day.

A template holds a full copy of each food, so editing or deleting a food,
recipe or custom meal later does not change it.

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
