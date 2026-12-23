// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';

/// The names `PhysiqueSounds.kt` knows the sounds by.
enum AppSound { tap, setDone, workoutDone }

/// PhysiqueOS's quiet sounds, and the switch that turns them off for this
/// phone. Android only: the sounds are part of its app.
class AppSounds {
  static const _channel = MethodChannel('physiqueos/sounds');
  static const _key = 'app-sounds';
  static final _log = Logger('AppSounds');

  final PhysiqueStore _store;
  final _enabled = ValueNotifier(true);

  AppSounds(this._store);

  /// Null where PhysiqueOS is not registered, such as before start-up.
  static AppSounds? get instance =>
      locator.isRegistered<AppSounds>() ? locator<AppSounds>() : null;

  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  ValueListenable<bool> get enabled => _enabled;

  Future<void> load() async {
    try {
      final stored = await _store.run((boxes) async => boxes.global.get(_key));
      _enabled.value = stored != 'off';
    } on Object catch (e, stack) {
      _log.warning('Could not read the sound setting', e, stack);
    }
  }

  Future<void> setEnabled(bool enabled) async {
    _enabled.value = enabled;
    try {
      await _store.run(
        (boxes) => boxes.global.put(_key, enabled ? 'on' : 'off'),
      );
    } on Object catch (e, stack) {
      _log.warning('Could not store the sound setting', e, stack);
    }
  }

  /// A sound that cannot be played is only ever missing.
  void play(AppSound sound) {
    if (!_enabled.value || !isSupported) return;
    unawaited(
      _channel
          .invokeMethod<void>(sound.name)
          .catchError(
            (Object e) => _log.fine('Could not play ${sound.name}: $e'),
          ),
    );
  }
}
