// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/domain/entity/water_intake_entity.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/physiqueos/features/home_widgets/data/widget_store.dart';

/// Where a tap on a widget leads.
enum WidgetPage { today, gym, add, start }

/// The widgets on the phone's home screen: writes what they show, and takes
/// over the water that was logged on them while the app was closed.
///
/// Android only. Nothing leaves the phone.
class HomeWidgets with WidgetsBindingObserver {
  static final _log = Logger('HomeWidgets');

  // The same names as in `PhysiqueWidgetData.kt`.
  static const numbersName = 'physiqueos_widgets';
  static const drinksName = 'physiqueos_widget_drinks';
  static const _tapName = 'physiqueos_widget_tap';

  final WidgetStore _store;

  /// Everything the widgets show, or without the user's [numbers] only the
  /// words for a widget that asks to open the app.
  final Future<Map<String, Object?>> Function({required bool numbers}) _read;
  final Future<bool> Function() _hasUserData;
  final Future<void> Function(WaterIntakeEntity drink) _addWater;

  /// Told when water was taken over.
  final void Function() _onWater;

  Future<void> _last = Future.value();
  bool _isLaunchRead = false;
  int _clears = 0;

  HomeWidgets(
    this._store, {
    required Future<Map<String, Object?>> Function({required bool numbers})
    read,
    required Future<bool> Function() hasUserData,
    required Future<void> Function(WaterIntakeEntity drink) addWater,
    required void Function() onWater,
  }) : _read = read,
       _hasUserData = hasUserData,
       _addWater = addWater,
       _onWater = onWater;

  /// One after the other, so that an older reading never replaces a newer one.
  /// A failure is only logged: a widget must not stand in the app's way.
  Future<void> _inTurn(Future<void> Function() work) =>
      _last = _last.then((_) async {
        try {
          await work();
        } on Object catch (e, stack) {
          _log.warning('Could not update the widgets', e, stack);
        }
      });

  /// Shows what is so now.
  Future<void> publish() => _inTurn(() async {
    await _takeInDrinks();
    final clears = _clears;
    final stamp = ProfileStamp.now();
    final numbers = await _read(numbers: await _hasUserData());
    // Meanwhile the profile was switched or deleted: these are not theirs.
    if (!stamp.isCurrent || clears != _clears) return;
    await _store.write(numbersName, jsonEncode(numbers));
    await _store.redraw();
  });

  /// Takes away everything about the user.
  Future<void> clear() {
    _clears++;
    return _inTurn(() async {
      await _store.write(drinksName, null);
      await _store.write(numbersName, jsonEncode(await _read(numbers: false)));
      await _store.redraw();
    });
  }

  /// Logs what was drunk by a tap on a widget, at the time of the tap.
  Future<void> _takeInDrinks() async {
    final stored = await _store.read(drinksName);
    if (stored == null) return;
    final drinks = _drinksIn(stored);
    if (drinks.isNotEmpty && await _hasUserData()) {
      // Each keeps its id, so one that is taken over again after a crash is
      // the same drink and not another one.
      for (final drink in drinks) {
        await _addWater(drink);
      }
      _onWater();
    }
    // Unless there was one more meanwhile, which the next run takes over.
    if (await _store.read(drinksName) == stored) {
      await _store.write(drinksName, null);
    }
  }

  static List<WaterIntakeEntity> _drinksIn(String stored) {
    try {
      return [
        for (final row in jsonDecode(stored) as List<dynamic>)
          if (row case {
            'id': final String id,
            'at': final int at,
            'ml': final int ml,
          })
            WaterIntakeEntity(
              id: id,
              dateTime: DateTime.fromMillisecondsSinceEpoch(at),
              amountMl: ml,
            ),
      ];
    } on FormatException catch (e) {
      _log.warning('Could not read the water logged on a widget', e);
      return const [];
    }
  }

  /// What the user wants to see: first the tap that started the app, if one
  /// did, then every other.
  Stream<WidgetPage> get taps async* {
    if (!_isLaunchRead) {
      _isLaunchRead = true;
      if (await _store.launchTap() case final uri?) {
        if (await _pageOf(uri) case final page?) yield page;
      }
    }
    await for (final uri in _store.taps) {
      if (await _pageOf(uri) case final page?) yield page;
    }
  }

  /// Null for a tap that was already followed: Android opens the app with the
  /// last one again when the user comes back from the list of open apps, and
  /// that must not start another workout.
  Future<WidgetPage?> _pageOf(Uri uri) async {
    final drawn = int.tryParse(uri.queryParameters['drawn'] ?? '');
    final page = WidgetPage.values.asNameMap()[uri.pathSegments.firstOrNull];
    if (drawn == null || page == null) return null;
    final last = int.tryParse(await _store.read(_tapName) ?? '') ?? 0;
    if (drawn <= last) return null;
    await _store.write(_tapName, '$drawn');
    // The next tap on the same widget is a new one.
    unawaited(publish());
    return page;
  }

  /// The widgets come into view when the app leaves it.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) unawaited(publish());
  }
}
