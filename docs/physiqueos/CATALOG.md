# Offline food catalog

PhysiqueOS has no Supabase backend. When `.env` does not configure one (seam
S10), `registerPhysiqueOS` replaces upstream's `SpFoodDataSource` with
`OfflineCatalogFoodDataSource`
(`lib/physiqueos/features/indian_food/data/offline_catalog_food_data_source.dart`),
which serves the reference-food search from a catalog bundled with the app.
Upstream's Food tab, portion picker, labels and AI meal resolver use it
unchanged, through the same interface. It never opens a network connection.

A configured self-hosted backend keeps upstream's data source; the catalog is
then not used.

## Source

The foods come from [USDA FoodData Central](https://fdc.nal.usda.gov/), which
states that its data are in the public domain and published under CC0 1.0. Two
releases are used:

| Source code | Release | Used for |
|---|---|---|
| `fdc_survey` | FNDDS Survey Foods 2021-2023, October 2024 | Dishes and cooked foods, with household portions |
| `fdc_sr_legacy` | SR Legacy, April 2018 | Raw pulses, grains, flours, oils, meat and vegetables |

These are American data. A dish has the values of USDA's recipe, not of an
Indian kitchen or shop, and its portions are cups rather than katoris. The
catalog has 255 foods; many regional dishes are not in it. Open Food Facts
search, custom meals and recipes cover the rest.

The gaps are listed under [Known gaps](#known-gaps).

Anuvaad's Indian Nutrient Databank (INDB) was considered first and is not used,
because it names no licence. Do not commit INDB data to this repository.

## Files

| File | Purpose |
|---|---|
| `assets/physiqueos/catalog/indian_food_catalog.json` | The catalog. Declared as an asset in `pubspec.yaml` (seam B7) |
| `assets/physiqueos/catalog/catalog_ids.txt` | Every food ID ever shipped, one `<food_id> <source> <source_code>` line each. Append-only. Not bundled |
| `tool/physiqueos/catalog/build_catalog.dart` | Builds both files from a downloaded release |
| `tool/physiqueos/catalog/release.json` | The pinned release: SHA-256 of each file, attribution, licence, and where the licence was confirmed (`permission`) |
| `tool/physiqueos/catalog/foods.json` | The reviewed foods, one line each: source, code, USDA's description, our name and state, and optionally `serving` (the portion shown first) and `aliases` |
| `tool/physiqueos/catalog/usda_source.dart` | Reads those foods from USDA's CSV downloads |
| `tool/physiqueos/catalog/search_words.json` | Groups of spellings and names that mean the same, such as roti and chapati |
| `tool/physiqueos/catalog/catalog_checks.dart` | The rules below, used by the builder and by CI |

## Building

1. Download the two zips named in `release.json` from
   [FoodData Central](https://fdc.nal.usda.gov/download-datasets/) into a
   folder outside the repository. Do not unpack them.
2. Look at a preview:

   ```bash
   dart run tool/physiqueos/catalog/build_catalog.dart --from <folder> --preview <folder outside the repository>
   ```

3. Write the app's files:

   ```bash
   dart run tool/physiqueos/catalog/build_catalog.dart --from <folder> --publish
   ```

The tool refuses files that are not the pinned release, a preview inside the
repository, and publishing without a stated licence.

### Adding a food

Add a line to `foods.json` and build. The build fails when the code's USDA
description is not the one on the line, when `serving` is not one of its
portions, and when its values cannot be right: energy more than 20% (and
25 kcal) away from the macros, negative values, more than 100 g of macros in
100 g. Check by eye as well:

- **The ingredients** (`input_food.csv`). The name must say what is in it: USDA's
  "Tea, hot, with milk" has sugar, and "fat added" is often a mix of oil and
  butter.
- **Water.** Left out for this reason: "Cheese, paneer" (whole milk that was
  never drained, 22 g of carbohydrate) and "Pakora" (batter water that would
  boil off, 125 kcal). Paneer is best logged from a product's label.
- **The species.** Atlantic mackerel is not sold as bangda, so it does not say
  so.

Dairy is read from the names of the food and all its ingredients. Portions that
are areas, ounces or packages are left out; the first one is USDA's usual
amount unless `serving` says otherwise.

A survey food gets a new code in each USDA release. Moving to a new release
therefore gives it a new ID here; the old ID stays reserved, and foods already
in the diary keep their own copy of the values.

## Format 1

```json
{
  "format": 1,
  "version": "usda-2024.10",
  "source": {
    "name": "…", "release": "…", "url": "…", "attribution": "…",
    "changes": "…", "licence": "…", "licence_url": "…", "permission": "…"
  },
  "foods": [
    {
      "food_id": 910000001,
      "source": "fdc_survey",
      "source_code": "2707715",
      "name": "Paratha, plain",
      "state": "cooked",
      "dairy": false,
      "energy_kcal_100": 326,
      "proteins_100": 6.36,
      "carbohydrates_100": 45.35,
      "fat_100": 13.2,
      "serving_size": "1 paratha",
      "serving_gram_weight": 70,
      "aliases": ["parantha plain", "parotta plain"],
      "portions": [{ "label": "1 paratha", "gram_weight": 70 }]
    }
  ]
}
```

Each food row uses the same snake_case keys as upstream's `SpFoodDTO`, plus
these catalog-only fields:

- `state`: `raw`, `cooked` or `prepared`;
- `dairy`: whether an ingredient is dairy, for the dairy badge ([DIET.md](DIET.md));
- `aliases`: extra names that search matches (regional and transliterated);
- `portions`: household portions. The food's detail screen takes its serving
  from `serving_size` and `serving_gram_weight`; the AI meal resolver reads
  `portions`.

The reader refuses a file with another `format`, a food without an ID, an ID
outside **910000000–919999999** or a duplicate ID. An unreadable catalog is
logged and searches return nothing, as if it were empty, instead of crashing
the Food tab.

Search matches every word of the query against the normalised name and
aliases. A food whose own name is the query comes first, then names that start
with it, then names that contain it as whole words, then partial words; shorter
names first among equals. It returns at most upstream's page size (20).

The All tab merges these with Open Food Facts using upstream's ranking, which
reads only the name. A food found through an alias alone is still listed there,
but below products whose name has the word. Put a food's common names in its
name ("Roti / Chapati") so that both rank well.

## Attribution

Upstream's food detail names the source of every catalog food and links to its
site. The licence page (Settings → About → View licenses) adds the citation,
the licence and what was changed, read from the catalog's `source`. An empty
catalog lists nothing. Catalog foods are never sent to Open Food Facts.

## ID rules

A logged food is stored with its ID, so an ID must keep meaning the same food
in every catalog version:

- never change or reuse an ID;
- add every new ID to `catalog_ids.txt` in the same change;
- never remove a line from the lock, even when a food leaves the catalog.

`ci_checks.dart` fails when a catalog ID is missing from the lock or belongs to
another food, when a lock line that is on the branch being merged into was
changed, moved or removed, and when a catalog with foods does not state its
source and licence.

## Known gaps

Foods an Indian user may well look for and will not find. None can be filled by
estimating: each needs a source with a licence that allows it, and a check
against USDA's or another lab's values.

| Kind | Missing |
|---|---|
| Left out on purpose | paneer and pakora: USDA has no entry that is clearly the Indian food |
| South | vada, uttapam, appam, idiyappam, puttu, pongal, rasam, avial, lemon rice, curd rice, bisi bele bath, coconut chutney |
| North | chole bhature, kulcha, tandoori roti, stuffed parathas, dal makhani, butter chicken, tandoori chicken, kadhi, aloo gobi, sarson ka saag, raita |
| West | poha, pav bhaji, vada pav, misal pav, dhokla, thepla, khandvi, thalipeeth, puran poli |
| East | litti chokha, macher jhol, luchi, chura, pitha, momos |
| Sweets | gulab jamun, rasgulla, jalebi, ladoo, halwa, kheer, sandesh, rasmalai, kulfi, chikki |
| Street food and snacks | pani puri, bhel puri, sev, namkeen, chaat, murukku, makhana, rusk |
| Drinks | lassi, chaas with spices, filter coffee, nimbu pani, sugar-cane juice, thandai |
| Grains and flours | ragi and bajra on their own (only mixed millets are there), sattu, vermicelli |
| Portions | katori, roti by diameter, ladle. Six foods have grams only: coconut water, desiccated coconut, raw mutton, raw tuna, raw and cooked prawns |

Not every food has every nutrient: USDA's entries leave some out, most often
sugars and vitamin D. The app shows those as unknown, never as zero.

Until then: packaged foods through Open Food Facts, the rest as the user's own
foods or recipes.
