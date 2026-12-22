// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:opennutritracker/core/utils/hive_db_provider.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_service.dart';

/// Runs [TargetService.captureUpstreamDays] whenever days may have been
/// written without PhysiqueOS's use cases (plan AD-7): once the app has
/// started, after a profile switch, and on every resume.
class TargetDayCapture with WidgetsBindingObserver {
  final TargetService _service;
  final HiveDBProvider _hive;
  late final void Function() _capture;

  TargetDayCapture(this._service, this._hive);

  /// Call during startup, outside upstream's tracked-day lock.
  void start() {
    // Upstream announces a switch while it still holds the lock, which is
    // reentrant by zone. Bound to this zone instead, the capture queues up
    // and runs when the switch is over.
    _capture = Zone.current.bindCallbackGuarded(
      () => unawaited(_service.captureUpstreamDays()),
    );
    _hive.addListener(_capture);
    WidgetsBinding.instance
      ..addObserver(this)
      // The first frame comes after upstream's startup repairs.
      ..addPostFrameCallback((_) => _capture());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _capture();
  }
}
