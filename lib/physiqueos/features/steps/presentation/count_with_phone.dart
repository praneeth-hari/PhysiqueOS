// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/physiqueos/core/presentation/save_or_tell.dart';
import 'package:opennutritracker/physiqueos/features/steps/domain/step_service.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Turns the phone's step counter on or off, and says why if it cannot.
Future<void> setCountsWithPhone(
  BuildContext context, {
  required bool on,
  required ProfileStamp startedOn,
}) async {
  final service = locator<StepService>();
  final l10n = physiqueStringsOf(context);
  final messenger = ScaffoldMessenger.of(context);
  PhoneCounting? result;
  final done = await saveOrTell(context, () async {
    if (on) {
      result = await service.startCountingWithPhone(startedOn: startedOn);
    } else {
      await service.stopCountingWithPhone(startedOn: startedOn);
    }
  });
  if (!done) return;
  messenger.hideCurrentSnackBar();
  switch (result) {
    case PhoneCounting.notAllowed:
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.stepsPhoneDenied),
          action: SnackBarAction(
            label: l10n.stepsPhoneSettings,
            onPressed: service.phone.openSettings,
          ),
        ),
      );
    case PhoneCounting.noAnswer:
      messenger.showSnackBar(SnackBar(content: Text(l10n.stepsPhoneMissing)));
    case PhoneCounting.started || null:
  }
}
