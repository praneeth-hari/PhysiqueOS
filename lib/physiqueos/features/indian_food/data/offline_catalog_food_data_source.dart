// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:flutter/services.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/utils/locator.dart';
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

  /// Where the foods come from: name, release, attribution, licence…
  final Map<String, String> source;
  final List<SpFoodDTO> foods;
  final Map<int, List<String>> aliases;

  /// Food id → has dairy, for the foods that say.
  final Map<int, bool> dairy;
  final Map<int, List<MealPortionEntity>> portions;

  const OfflineCatalog({
    required this.version,
    this.source = const {},
    required this.foods,
    required this.aliases,
    this.dairy = const {},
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
    final dairy = <int, bool>{};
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
      if (map['dairy'] case final bool hasDairy) dairy[id] = hasDairy;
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
      source: {
        for (final MapEntry(:key, :value)
            in (json['source'] as Map<String, dynamic>? ?? const {}).entries)
          if (value is String) key: value,
      },
      foods: foods,
      aliases: aliases,
      dairy: dairy,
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

  /// The catalog, also where another food source is searched.
  static Future<OfflineCatalog> bundled() =>
      switch (locator<SpFoodDataSource>()) {
        final OfflineCatalogFoodDataSource source => source.catalog,
        _ => OfflineCatalogFoodDataSource().catalog,
      };

  Future<OfflineCatalog> _load() async {
    try {
      return OfflineCatalog.parse(await _loadCatalog());
    } catch (error, stackTrace) {
      log.severe('Offline food catalog unreadable', error, stackTrace);
      return OfflineCatalog.empty;
    }
  }

  /// Foods whose name or an alias contains every word of [searchString],
  /// best first (see [_rank]), then shorter names. At most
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

    final matches = <(SpFoodDTO, int)>[];
    for (final food in source.foods) {
      final ranks = [
        for (final text in [food.name ?? '', ...?source.aliases[food.foodId]])
          ?_rank(text, query, words),
      ];
      if (ranks.isNotEmpty) matches.add((food, ranks.min));
    }
    matches.sort((a, b) {
      final byRank = a.$2 - b.$2;
      if (byRank != 0) return byRank;
      return (a.$1.name ?? '').length.compareTo((b.$1.name ?? '').length);
    });
    return [
      for (final match in matches.take(SPConst.maxNumberOfItems)) match.$1,
    ];
  }

  /// How well [text] matches, lower is better, or null when it lacks a word.
  /// Whole words come before parts of words, so "dal" finds "Dal makhani"
  /// before "Dalma"; and one of a food's own names, as in "Chapati/Roti",
  /// comes before a longer name that contains it.
  static int? _rank(String text, String query, List<String> words) {
    final normalized = _normalize(text);
    if (!words.every(normalized.contains)) return null;
    if (text.split(RegExp('[/(),]')).map(_normalize).contains(query)) return 0;
    if ('$normalized '.startsWith('$query ')) return 1;
    if (' $normalized '.contains(' $query ')) return 2;
    if (normalized.startsWith(query)) return 3;
    return 4;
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
