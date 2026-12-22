// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/reload_diary_and_trends.dart';
import 'package:opennutritracker/features/home/presentation/bloc/home_bloc.dart';
import 'package:opennutritracker/features/settings/presentation/bloc/settings_bloc.dart';

/// Gives today the goals of the targets just saved. Like upstream's goal
/// dialogs: Home computes today's goal, but the Diary reads it from the stored
/// day.
Future<void> applyTargetsToToday() async {
  final settings = locator<SettingsBloc>();
  await settings.updateTrackedDay(await settings.getCurrentLogicalDay());
  settings.add(LoadSettingsEvent());
  locator<HomeBloc>().add(const LoadItemsEvent());
  reloadDiaryAndTrends();
}
