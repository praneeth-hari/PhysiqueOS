// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/reload_diary_and_trends.dart';
import 'package:opennutritracker/features/home/presentation/bloc/home_bloc.dart';

/// Reloads upstream's screens after something was logged or removed.
void refreshLoggedDays() {
  locator<HomeBloc>().add(const LoadItemsEvent());
  reloadDiaryAndTrends();
}
