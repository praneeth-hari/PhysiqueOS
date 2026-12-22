// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/foundation.dart';
import 'package:opennutritracker/features/add_meal/data/data_sources/sp_food_data_source.dart';
import 'package:opennutritracker/physiqueos/features/indian_food/data/offline_catalog_food_data_source.dart';

bool _registered = false;

/// Lists the food catalog's source in the app's licence page (Settings →
/// About → View licenses). Upstream's food detail already names the source of
/// each food; this adds the citation, the licence and what was changed.
///
/// [dataSource] is read when the page opens. An empty catalog lists nothing.
void registerCatalogAttribution(SpFoodDataSource Function() dataSource) {
  if (_registered) return; // Entries cannot be removed, so add one only.
  _registered = true;
  LicenseRegistry.addLicense(() => catalogLicenses(dataSource()));
}

/// The licence page entry for [dataSource]'s catalog, if it has foods.
@visibleForTesting
Stream<LicenseEntry> catalogLicenses(SpFoodDataSource dataSource) async* {
  if (dataSource is! OfflineCatalogFoodDataSource) return;
  final catalog = await dataSource.catalog;
  if (catalog.foods.isEmpty) return;
  final source = catalog.source;
  yield LicenseEntryWithLineBreaks(
    [source['name'] ?? 'Food catalog'],
    [
      source['attribution'],
      source['release'],
      source['url'],
      if ((source['licence'], source['licence_url']) case (
        final licence?,
        final url,
      ))
        [licence, ?url].join('\n\n'),
      source['changes'],
    ].nonNulls.join('\n\n'),
  );
}
