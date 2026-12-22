// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:logging/logging.dart';

/// Runs work that catches up with what happened outside PhysiqueOS: once the
/// app has started, on every resume, and when the data was changed as a whole (a
/// profile switch, an imported backup).
class CatchUp with WidgetsBindingObserver {
  static final _log = Logger('CatchUp');

  final Listenable _changes;
  final Future<void> Function() _work;
  late final void Function() _run;

  CatchUp(this._changes, this._work);

  /// Call during startup, outside upstream's tracked-day lock.
  void start() {
    // Upstream announces a switch while it still holds the lock, which is
    // reentrant by zone. Bound to this zone instead, the work queues up and
    // runs when the switch is over.
    _run = Zone.current.bindCallbackGuarded(() => unawaited(_guarded()));
    _changes.addListener(_run);
    WidgetsBinding.instance
      ..addObserver(this)
      // The first frame comes after upstream's startup repairs.
      ..addPostFrameCallback((_) => _run());
  }

  Future<void> _guarded() async {
    try {
      await _work();
    } on Object catch (e, stack) {
      _log.warning('Could not catch up; the next run tries again', e, stack);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _run();
  }
}
