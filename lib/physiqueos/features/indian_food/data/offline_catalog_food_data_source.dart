// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/features/add_meal/data/data_sources/sp_food_data_source.dart';
import 'package:opennutritracker/features/add_meal/data/dto/sp/sp_const.dart';
import 'package:opennutritracker/features/add_meal/data/dto/sp/sp_food_dto.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_portion_entity.dart';

/// The bundled, read-only reference-food catalog (plan AD-6).
const offlineCatalogAsset =
    'assets/physiqueos/catalog/indian_food_catalog.json';

/// The only catalog file format this build reads.
const offlineCatalogFormat = 1;

/// Catalog food ids live in this range so they never collide with upstream's
/// backend ids or with each other across catalog versions.
const offlineCatalogMinId = 910000000;
const offlineCatalogMaxId = 919999999;

/// One parsed catalog: foods as upstream's [SpFoodDTO], plus the search
/// aliases and household portions the DTO has no field for.
class OfflineCatalog {
  final String version;
  final List<SpFoodDTO> foods;
  final Map<int, List<String>> aliases;
  final Map<int, List<MealPortionEntity>> portions;

  const OfflineCatalog({
    required this.version,
    required this.foods,
    required this.aliases,
    required this.portions,
  });

  static const empty = OfflineCatalog(
    version: 'none',
    foods: [],
    aliases: {},
    portions: {},
  );

  /// Parses and validates a catalog file. Throws [FormatException] on an
  /// unknown format, a missing or out-of-range id, or a duplicate id.
  factory OfflineCatalog.parse(String source) {
    final json = jsonDecode(source);
    if (json is! Map<String, dynamic>) {
      throw const FormatException('catalog root must be an object');
    }
    if (json['format'] != offlineCatalogFormat) {
      throw FormatException('unsupported catalog format ${json['format']}');
    }
    final foods = <SpFoodDTO>[];
    final aliases = <int, List<String>>{};
    final portions = <int, List<MealPortionEntity>>{};
    for (final row in (json['foods'] as List<dynamic>? ?? const [])) {
      final map = row as Map<String, dynamic>;
      final food = SpFoodDTO.fromJson(map);
      final id = food.foodId;
      if (id == null || id < offlineCatalogMinId || id > offlineCatalogMaxId) {
        throw FormatException('catalog food id out of range: $id');
      }
      if (portions.containsKey(id)) {
        throw FormatException('duplicate catalog food id: $id');
      }
      foods.add(food);
      aliases[id] = [
        for (final alias in (map['aliases'] as List<dynamic>? ?? const []))
          alias as String,
      ];
      portions[id] = [
        for (final p in (map['portions'] as List<dynamic>? ?? const []))
          MealPortionEntity(
            label: (p as Map<String, dynamic>)['label'] as String,
            gramWeight: (p['gram_weight'] as num).toDouble(),
            localized: false,
          ),
      ];
    }
    return OfflineCatalog(
      version: '${json['version']}',
      foods: foods,
      aliases: aliases,
      portions: portions,
    );
  }
}

/// Serves reference-food search from the bundled catalog instead of the
/// Supabase backend. Registered by `registerPhysiqueOS` in place of
/// [SpFoodDataSource] only when Supabase is not configured (seam S10), so
/// upstream's labelling, portion picker, Food tab and AI resolver keep
/// working unchanged.
///
/// Fully offline: it never opens a network connection and never touches
/// Open Food Facts. The catalog is loaded once, lazily.
class OfflineCatalogFoodDataSource implements SpFoodDataSource {
  @override
  final log = Logger('OfflineCatalogFoodDataSource');

  final Future<String> Function() _loadCatalog;
  Future<OfflineCatalog>? _catalog;

  OfflineCatalogFoodDataSource({Future<String> Function()? loadCatalog})
    : _loadCatalog =
          loadCatalog ?? (() => rootBundle.loadString(offlineCatalogAsset));

  Future<OfflineCatalog> get catalog => _catalog ??= _load();

  Future<OfflineCatalog> _load() async {
    try {
      return OfflineCatalog.parse(await _loadCatalog());
    } catch (error, stackTrace) {
      log.severe('Offline food catalog unreadable', error, stackTrace);
      return OfflineCatalog.empty;
    }
  }

  /// Foods whose name or an alias contains every word of [searchString],
  /// best first: names starting with the query, then shorter names. At most
  /// [SPConst.maxNumberOfItems], as upstream's backend search returns.
  /// [forResolution] is accepted for the interface; every catalog row has
  /// the same standing for the resolver.
  @override
  Future<List<SpFoodDTO>> fetchSearchWordResults(
    String searchString, {
    bool forResolution = false,
  }) async {
    final query = _normalize(searchString);
    final words = query.split(' ').where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return const [];
    final source = await catalog;

    final matches = <(SpFoodDTO, String)>[];
    for (final food in source.foods) {
      final texts = [
        _normalize(food.name ?? ''),
        for (final alias in source.aliases[food.foodId] ?? const <String>[])
          _normalize(alias),
      ];
      for (final text in texts) {
        if (words.every(text.contains)) {
          matches.add((food, text));
          break;
        }
      }
    }
    matches.sort((a, b) {
      final aPrefix = a.$2.startsWith(query) ? 0 : 1;
      final bPrefix = b.$2.startsWith(query) ? 0 : 1;
      if (aPrefix != bPrefix) return aPrefix - bPrefix;
      return a.$2.length.compareTo(b.$2.length);
    });
    return [
      for (final match in matches.take(SPConst.maxNumberOfItems)) match.$1,
    ];
  }

  /// Catalog names are already English; there is nothing to translate.
  @override
  Future<Map<int, String>> fetchPortionLabels(List<int> foodIds) async =>
      const {};

  @override
  Future<Map<int, List<MealPortionEntity>>?> fetchPortions(
    List<int> foodIds,
  ) async {
    if (foodIds.isEmpty) return const {};
    final source = await catalog;
    return {
      for (final id in foodIds)
        if (source.portions[id]?.isNotEmpty ?? false) id: source.portions[id]!,
    };
  }

  static String _normalize(String text) =>
      text.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
}
