# Diet

Settings → Goals → Diet. For now one preference: avoiding dairy. While it is
off, nothing of this shows anywhere.

A food's answer comes from the first of these that has one:

1. the user's own answer, given on the food's detail screen;
2. the food catalog's `dairy` field;
3. Open Food Facts' allergen, trace and ingredient tags, for its products;
4. the words in the food's name (`dairy_words.dart`), such as "paneer". It
   knows that coconut milk and peanut butter are not dairy;
5. otherwise it is not known, and the app says so.

The answers are "Contains dairy", "May contain dairy", "Probably no dairy" and
"Not known". The app never says a food is free of dairy, and every place that
shows an answer in full also says it is not a guarantee.

"Hide dairy" leaves out foods that contain or may contain dairy. Foods nothing
is known about stay, and a note above the results says so.

## Open Food Facts

Upstream's product request has no ingredients, so
`OffDairyDataSource` asks for them: only while the user avoids dairy, only for a
product they open, and once per product for 60 days. It sends the barcode, as
upstream does. After a refusal or an outage it is quiet for 5 minutes. An
allergen list that is simply empty counts as "not known".

## Meal ideas

Today → What can I eat? shows what is left of the day's calories and macros,
the same goal and foods as the dashboard, and ideas that fit
(`lib/physiqueos/features/meal_ideas/`).

- `idea_foods.dart` lists the meals. It says which catalog foods go together,
  who eats them and in what amounts; every nutrition value comes from the
  [catalog](CATALOG.md). A food that is not there is never suggested.
- A meal gets its share of what is left, by the shares set for the meals. No
  idea has more calories than are left, and there are none once they are used
  up.
- The user says whether they eat meat and eggs before the first idea. Avoiding
  dairy, above, leaves out foods that have or may have it.
- What the user eats and has at home belongs to the profile and is in the
  backup (`physiqueos/meal_ideas.json`).

## Storage

Preferences and corrections belong to the profile and are in the backup
(`physiqueos/diet.json`). Open Food Facts' answers are kept once for the
installation and are not backed up.
