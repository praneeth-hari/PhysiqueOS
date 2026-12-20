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

## Status in M0b

The data source, file format, ID lock and their tests are in place. **The
bundled catalog is empty**: Food-tab searches return no reference foods until
milestone M4 builds the catalog from a pinned, checksummed release of the
Anuvaad Indian Nutrient Databank (INDB, CC BY 4.0). Open Food Facts search,
custom meals, recipes and recent foods work as before.

## Files

| File | Purpose |
|---|---|
| `assets/physiqueos/catalog/indian_food_catalog.json` | The catalog. Declared as an asset in `pubspec.yaml` (seam B7) |
| `assets/physiqueos/catalog/catalog_ids.txt` | Every food ID ever shipped, one `<food_id> <source_code>` line each. Append-only. Not bundled |

## Format 1

```json
{
  "format": 1,
  "version": "2026.1",
  "source": { "name": "…", "licence": "CC BY 4.0", "url": "…", "release": "…" },
  "foods": [
    {
      "food_id": 910000001,
      "source": "indb",
      "source_code": "ASC001",
      "name": "Dal, toor, cooked",
      "energy_kcal_100": 100,
      "proteins_100": 6.8,
      "carbohydrates_100": 15.1,
      "fat_100": 1.2,
      "aliases": ["arhar dal", "tuvar dal"],
      "portions": [{ "label": "1 katori", "gram_weight": 150 }]
    }
  ]
}
```

Each food row uses the same snake_case keys as upstream's `SpFoodDTO`, plus
two optional catalog-only fields:

- `aliases`: extra names that search matches (regional and transliterated);
- `portions`: household portions shown by upstream's portion picker.

The reader refuses a file with another `format`, a food without an ID, an ID
outside **910000000–919999999** or a duplicate ID. An unreadable catalog is
logged and searches return nothing, as if it were empty, instead of crashing
the Food tab.

Search matches every word of the query against the normalised name and
aliases, puts prefix matches first, then shorter names, and returns at most
upstream's page size (20).

## ID rules

A logged food is stored with its ID, so an ID must keep meaning the same food
in every catalog version:

- never change or reuse an ID;
- add every new ID to `catalog_ids.txt` in the same change;
- never remove a line from the lock, even when a food leaves the catalog.

A test fails when a catalog ID is missing from the lock.
