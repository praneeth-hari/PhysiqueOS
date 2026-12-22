// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:logging/logging.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Runs [save] and shows a message if it fails. Returns whether it worked.
Future<bool> saveOrTell(
  BuildContext context,
  Future<void> Function() save,
) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final message = physiqueStringsOf(context).physiqueSaveError;
  try {
    await save();
    return true;
  } on Object catch (e, stack) {
    Logger('PhysiqueOS').severe('Could not save', e, stack);
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
    return false;
  }
}
