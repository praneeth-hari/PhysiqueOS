// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/features/home_widgets/domain/home_widgets.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/training_week_loader.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/start_workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_screen.dart';

/// Takes the user where they tapped on a widget of the home screen. Around the
/// main screen, so not before the setup is done.
class WidgetTaps extends StatefulWidget {
  /// Shows the tab with this id.
  final ValueChanged<String> onOpen;
  final VoidCallback onAdd;
  final Widget child;

  const WidgetTaps({
    super.key,
    required this.onOpen,
    required this.onAdd,
    required this.child,
  });

  @override
  State<WidgetTaps> createState() => _WidgetTapsState();
}

class _WidgetTapsState extends State<WidgetTaps> {
  final _starter = WorkoutStarter();
  StreamSubscription<WidgetPage>? _taps;

  @override
  void initState() {
    super.initState();
    if (!locator.isRegistered<HomeWidgets>()) return;
    _taps = locator<HomeWidgets>().taps.listen(_follow);
  }

  @override
  void dispose() {
    unawaited(_taps?.cancel());
    super.dispose();
  }

  void _follow(WidgetPage page) {
    if (!mounted) return;
    final route = ModalRoute.of(context);
    final isOnTop = route?.isCurrent ?? true;
    switch (page) {
      // Like the app's icon: what was open stays open.
      case WidgetPage.today:
        if (isOnTop) widget.onOpen('nav-home');
      case WidgetPage.gym:
        if (isOnTop) widget.onOpen('nav-gym');
      case WidgetPage.add:
        _showMainScreen(route);
        widget.onAdd();
      case WidgetPage.start:
        _showMainScreen(route);
        widget.onOpen('nav-gym');
        unawaited(_train());
    }
  }

  void _showMainScreen(ModalRoute<dynamic>? main) {
    if (main != null && !main.isCurrent) {
      Navigator.of(context).popUntil((route) => route == main);
    }
  }

  /// Goes on with the running workout, or starts today's. With neither, the
  /// Gym is the place to choose one.
  Future<void> _train() async {
    final running = (await locator<WorkoutRepository>().getSessions())
        .firstWhereOrNull((session) => !session.isFinished);
    final due = running == null ? (await loadTrainingWeek())?.dueToday : null;
    if (!mounted) return;
    if (running != null) {
      await WorkoutScreen.open(context, running);
    } else if (due != null) {
      await _starter.start(
        context,
        name: due.routine.name,
        exercises: due.routine.exercises,
        routineId: due.routine.id,
      );
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
