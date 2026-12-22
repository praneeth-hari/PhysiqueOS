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

## Status in M4

The builder, checks, search and attribution are in place. **The bundled
catalog is still empty**, because the licence of the intended source, Anuvaad's
Indian Nutrient Databank (INDB), is not confirmed. Its
[page](https://www.anuvaad.org.in/indian-nutrient-databank/) says
"open-access" and names no licence; neither do its spreadsheet and GitHub
repository. Do not commit INDB data, a preview or a catalog built from it to
this public repository until `release.json` can state the licence and where it
was confirmed. Open Food Facts search, custom meals, recipes and recent foods
do not depend on the catalog.

## Files

| File | Purpose |
|---|---|
| `assets/physiqueos/catalog/indian_food_catalog.json` | The catalog. Declared as an asset in `pubspec.yaml` (seam B7) |
| `assets/physiqueos/catalog/catalog_ids.txt` | Every food ID ever shipped, one `<food_id> <source> <source_code>` line each. Append-only. Not bundled |
| `tool/physiqueos/catalog/build_catalog.dart` | Builds both files from a downloaded release |
| `tool/physiqueos/catalog/release.json` | The pinned release: SHA-256 of each file, attribution, licence, and where the licence was confirmed (`permission`) |
| `tool/physiqueos/catalog/curation.json` | Reviewed decisions per source code: `exclude` or `include` with the reason, `name`, `aliases` |
| `tool/physiqueos/catalog/search_words.json` | Groups of spellings and names that mean the same, such as roti and chapati |
| `tool/physiqueos/catalog/catalog_checks.dart` | The rules below, used by the builder and by CI |

## Building

1. Download `INDB.xlsx` and `recipes.xlsx` of the pinned release into a folder
   outside the repository.
2. Look at a preview, which also lists every food left out and why:

   ```bash
   dart run tool/physiqueos/catalog/build_catalog.dart --from <folder> --preview <folder outside the repository>
   ```

3. Fill in `licence`, `licence_url` and `permission` in `release.json` once
   they are confirmed, then write the app's files:

   ```bash
   dart run tool/physiqueos/catalog/build_catalog.dart --from <folder> --publish
   ```

The tool refuses files that are not the pinned release, a preview inside the
repository, and publishing without a stated licence.

### What is left out

- A recipe with one oil entry of 100 g or more. INDB counts frying oil as
  eaten, so a samosa comes to several times its real energy. This also drops
  some cakes and pickles that do contain that much; `include` brings one back.
- Values that cannot be right: energy more than 20% (and 25 kcal) away from
  the macros, negative values, more than 100 g of macros in 100 g.
- Recipes that `curation.json` excludes, mostly because cooking water that is
  thrown away was counted, or water that is absorbed was not.

INDB gives a serving's energy, not its weight, so the weight is calculated from
it. Servings that are a whole container or dish, or weigh more than 450 g
(150 g for a "piece"), are dropped and the food is logged by weight.

INDB's free sugars are not total sugars, so sugars stay unknown.

## Format 1

```json
{
  "format": 1,
  "version": "2026.1",
  "source": {
    "name": "…", "release": "…", "url": "…", "attribution": "…",
    "changes": "…", "licence": "…", "licence_url": "…", "permission": "…"
  },
  "foods": [
    {
      "food_id": 910000001,
      "source": "indb",
      "source_code": "ASC001",
      "name": "Dal, toor, cooked",
      "state": "cooked",
      "dairy": false,
      "energy_kcal_100": 100,
      "proteins_100": 6.8,
      "carbohydrates_100": 15.1,
      "fat_100": 1.2,
      "serving_size": "1 katori",
      "serving_gram_weight": 150,
      "aliases": ["arhar dal", "tuvar dal"],
      "portions": [{ "label": "1 katori", "gram_weight": 150 }]
    }
  ]
}
```

Each food row uses the same snake_case keys as upstream's `SpFoodDTO`, plus
these catalog-only fields:

- `state`: `raw`, `cooked` or `prepared`;
- `dairy`: whether an ingredient is dairy. Nothing reads it yet;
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
name ("Chapati/Roti") so that both rank well.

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
