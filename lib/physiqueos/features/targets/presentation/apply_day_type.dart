// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/domain/usecase/add_tracked_day_usecase.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/reload_diary_and_trends.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/features/home/presentation/bloc/home_bloc.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_profile.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/usecase/physique_add_tracked_day_usecase.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Gives [day] the targets of [type] and reloads what shows them. Says so when
/// that fails. [startedOn] is from when [day] was read.
Future<void> applyDayType(
  BuildContext context,
  DateTime day,
  TargetDayType type, {
  required ProfileStamp startedOn,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final error = physiqueStringsOf(context).targetsDayError;
  var applied = false;
  try {
    final trackedDays = locator<AddTrackedDayUsecase>();
    applied =
        trackedDays is PhysiqueAddTrackedDayUsecase &&
        await trackedDays.applyDayType(day, type, startedOn: startedOn);
  } on Object catch (e, stack) {
    Logger('applyDayType').severe('Could not change a day', e, stack);
  }
  if (!applied) {
    messenger.showSnackBar(SnackBar(content: Text(error)));
  }
  // After a failure too: part of it may have been written.
  locator<HomeBloc>().add(const LoadItemsEvent());
  reloadDiaryAndTrends();
}
