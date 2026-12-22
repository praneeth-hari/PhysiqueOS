// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:opennutritracker/physiqueos/features/progress/domain/progress_service.dart';
import 'package:opennutritracker/physiqueos/features/recap/domain/weekly_recap.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout_activity_linker.dart';

/// Makes [WeeklyRecap]s; stores nothing itself.
class RecapService {
  final ProgressService _progress;
  final WorkoutActivityLinker _linker;

  const RecapService(this._progress, this._linker);

  Future<DateTime> today() => _progress.today();

  /// The recap of the week [day] is in.
  Future<WeeklyRecap> weekOf(DateTime day) async => WeeklyRecap.of(
    await _progress.read(),
    monday: mondayOf(day),
    estimateKcal: (session) =>
        _linker.estimateKcal(session.minutes, session.effort),
  );

  /// This week's, on its Sunday, unless nothing was logged.
  Future<WeeklyRecap?> ready() async {
    final today = await this.today();
    if (today.weekday != DateTime.sunday) return null;
    final recap = await weekOf(today);
    return recap.isEmpty ? null : recap;
  }
}
