// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';

import 'package:logging/logging.dart';
import 'package:opennutritracker/physiqueos/core/store/json_records.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/features/diet/domain/dairy_check.dart';

/// [hideDairy] only matters while [avoidDairy] is on.
typedef DietPreferences = ({bool avoidDairy, bool hideDairy});

typedef _OffAnswer = ({DairyStatus status, DateTime day});

/// The active profile's diet preferences and corrections, and the
/// installation's copy of what Open Food Facts said about a product.
class DietRepository {
  static const backupFileName = 'physiqueos/diet.json';
  static const _preferencesId = 'preferences';
  static const _cacheKey = 'dietOffCache';

  /// Products change their recipe, so an answer is asked for again after this.
  static const _cacheAge = Duration(days: 60);
  static const _cacheSize = 1000;

  static final _log = Logger('DietRepository');

  final PhysiqueStore _store;
  final JsonRecords<DietPreferences> _preferences;
  final JsonRecords<DairyStatus> _corrections;
  final DateTime Function() _now;

  DietRepository(this._store, {DateTime Function()? now})
    : _now = now ?? DateTime.now,
      _preferences = JsonRecords(
        _store,
        prefix: 'diet',
        fromJson: (json) => (
          avoidDairy: json['avoidDairy'] as bool,
          hideDairy: json['hideDairy'] as bool,
        ),
        toJson: (record) => {
          'avoidDairy': record.avoidDairy,
          'hideDairy': record.hideDairy,
        },
      ),
      _corrections = JsonRecords(
        _store,
        prefix: 'dietCorrection',
        fromJson: (json) =>
            DairyStatus.byName(json['dairy']) ??
            (throw FormatException('Not a status', json['dairy'])),
        toJson: (record) => {'dairy': record.name},
      );

  RecordsBackupContributor get backup =>
      RecordsBackupContributor(backupFileName, [_preferences, _corrections]);

  Future<DietPreferences> getPreferences() async =>
      await _preferences.get(_preferencesId) ??
      (avoidDairy: false, hideDairy: false);

  Future<void> savePreferences(DietPreferences preferences) =>
      _saved(_preferences.put(_preferencesId, preferences));

  /// The user's own answers, by food key.
  Future<Map<String, DairyStatus>> getCorrections() => _corrections.getAll();

  /// Null takes the correction back.
  Future<void> saveCorrection(String foodKey, DairyStatus? status) => _saved(
    status == null
        ? _corrections.delete(foodKey)
        : _corrections.put(foodKey, status),
  );

  static Future<void> _saved(Future<bool> write) async {
    if (!await write) throw StateError('The profile changed meanwhile');
  }

  /// Barcode → what Open Food Facts said. [DairyStatus.unknown] is an answer
  /// too: it was asked and could not tell.
  Future<Map<String, DairyStatus>> getOffAnswers() async => {
    for (final MapEntry(:key, :value) in (await _cache()).entries)
      key: value.status,
  };

  Future<void> saveOffAnswer(String barcode, DairyStatus status) =>
      _store.run((boxes) async {
        final cache = await _cache()
          ..remove(barcode)
          ..[barcode] = (status: status, day: _now());
        final newest = cache.entries.skip(
          cache.length > _cacheSize ? cache.length - _cacheSize : 0,
        );
        await boxes.global.put(
          _cacheKey,
          jsonEncode({
            for (final MapEntry(:key, :value) in newest)
              key: [value.status.name, value.day.toIso8601String()],
          }),
        );
      });

  Future<Map<String, _OffAnswer>> _cache() async =>
      await _store.run((boxes) async {
        final stored = boxes.global.get(_cacheKey);
        if (stored == null) return <String, _OffAnswer>{};
        try {
          final oldest = _now().subtract(_cacheAge);
          final result = <String, _OffAnswer>{};
          for (final MapEntry(:key, :value)
              in (jsonDecode(stored) as Map<String, dynamic>).entries) {
            final [name, day] = value as List<dynamic>;
            final status = DairyStatus.byName(name);
            final asked = DateTime.parse(day as String);
            if (status != null && asked.isAfter(oldest)) {
              result[key] = (status: status, day: asked);
            }
          }
          return result;
        } on Object catch (e, stack) {
          _log.warning('Dropped an unreadable cache', e, stack);
          return <String, _OffAnswer>{};
        }
      }) ??
      {};
}
