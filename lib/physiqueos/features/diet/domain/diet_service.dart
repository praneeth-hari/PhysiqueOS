// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';
import 'package:opennutritracker/physiqueos/features/diet/data/diet_repository.dart';
import 'package:opennutritracker/physiqueos/features/diet/data/off_dairy_data_source.dart';
import 'package:opennutritracker/physiqueos/features/diet/domain/dairy_check.dart';
import 'package:opennutritracker/physiqueos/features/diet/domain/dairy_words.dart';

/// Says whether a food has dairy (plan AD-8): the user's own answer first,
/// then the catalog, Open Food Facts, and the words in the food's name.
///
/// Kept in memory, because a list of foods asks for every row it draws.
class DietService extends ChangeNotifier {
  static final _log = Logger('DietService');

  final DietRepository _repository;
  final OffDairyDataSource _off;

  /// Catalog food id → has dairy.
  final Future<Map<int, bool>> Function() _catalogDairy;

  DietPreferences _preferences = (avoidDairy: false, hideDairy: false);
  Map<String, DairyStatus> _corrections = const {};
  Map<String, DairyStatus> _offAnswers = const {};
  Map<int, bool> _catalog = const {};
  final _asking = <String>{};
  int _reads = 0;

  DietService(this._repository, this._off, this._catalogDairy);

  bool get avoidsDairy => _preferences.avoidDairy;
  bool get hidesDairy => _preferences.avoidDairy && _preferences.hideDairy;

  /// Reads everything again: at the start, after a profile switch or an
  /// import.
  Future<void> reload() async {
    final read = ++_reads;
    try {
      final preferences = await _repository.getPreferences();
      final corrections = await _repository.getCorrections();
      final offAnswers = await _repository.getOffAnswers();
      final catalog = await _catalogDairy();
      if (read != _reads) return; // A newer read is on its way.
      _preferences = preferences;
      _corrections = corrections;
      _offAnswers = offAnswers;
      _catalog = catalog;
      notifyListeners();
    } on Object catch (e, stack) {
      _log.warning('Could not read the diet preferences', e, stack);
    }
  }

  /// Shows nothing of the profile being left, then reads the new one.
  void onProfileChanged() {
    _preferences = (avoidDairy: false, hideDairy: false);
    _corrections = const {};
    reload();
  }

  DairyCheck check(MealEntity meal) {
    if (_corrections[keyOf(meal)] case final status?) {
      return (status: status, source: DairySource.user);
    }
    if (_catalog[int.tryParse(meal.code ?? '')] case final dairy?
        when meal.source == MealSourceEntity.fdc) {
      return (
        status: dairy ? DairyStatus.contains : DairyStatus.likelyFree,
        source: DairySource.catalog,
      );
    }
    if (_offAnswers[meal.code] case final status?
        when meal.source == MealSourceEntity.off &&
            status != DairyStatus.unknown) {
      return (status: status, source: DairySource.openFoodFacts);
    }
    return switch (dairyFromWords(meal.name ?? '')) {
      true => (status: DairyStatus.contains, source: DairySource.name),
      false => (status: DairyStatus.likelyFree, source: DairySource.name),
      null => (status: DairyStatus.unknown, source: DairySource.none),
    };
  }

  /// Whether the filter leaves [meal] out. A food nothing is known about
  /// stays: hiding it would suggest the others are safe.
  bool hides(MealEntity meal) =>
      hidesDairy &&
      switch (check(meal).status) {
        DairyStatus.contains || DairyStatus.mayContain => true,
        DairyStatus.likelyFree || DairyStatus.unknown => false,
      };

  Future<void> setPreferences({bool? avoidDairy, bool? hideDairy}) async {
    await _repository.savePreferences((
      avoidDairy: avoidDairy ?? _preferences.avoidDairy,
      hideDairy: hideDairy ?? _preferences.hideDairy,
    ));
    await reload();
  }

  /// Records what the user knows about [meal]; null goes back to the app's
  /// own answer.
  Future<void> correct(MealEntity meal, DairyStatus? status) async {
    await _repository.saveCorrection(keyOf(meal), status);
    await reload();
  }

  /// Asks Open Food Facts about [meal] once, if it is one of its products and
  /// the user avoids dairy.
  Future<void> lookUp(MealEntity meal) async {
    final barcode = meal.code;
    if (!avoidsDairy ||
        meal.source != MealSourceEntity.off ||
        barcode == null ||
        _offAnswers.containsKey(barcode) ||
        !_asking.add(barcode)) {
      return;
    }
    try {
      final status = await _off.fetch(barcode);
      if (status == null) return;
      await _repository.saveOffAnswer(barcode, status);
      _offAnswers = {..._offAnswers, barcode: status};
      notifyListeners();
    } on Object catch (e, stack) {
      _log.warning('Could not keep the answer for a product', e, stack);
    } finally {
      _asking.remove(barcode);
    }
  }

  static String keyOf(MealEntity meal) =>
      '${meal.source.name}:${meal.code ?? meal.name ?? ''}';
}
