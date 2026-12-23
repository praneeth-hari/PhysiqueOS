// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/features/settings/presentation/widgets/settings_rows.dart';
import 'package:opennutritracker/features/settings/settings_screen.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// A few of upstream's settings on a page of their own.
enum SettingsPart {
  units,
  backup;

  String title(PhysiqueStrings l10n) => switch (this) {
    units => l10n.youUnits,
    backup => l10n.youBackup,
  };

  List<String> _headers(S s) => switch (this) {
    units => [s.settingsCategoryUnits],
    backup => [s.settingsCategoryData, s.settingsCategoryAbout],
  };
}

/// Of upstream's settings [rows] only those below the headers of [part], or all
/// of them without one (seam S18).
List<Widget> settingsOfPart(
  BuildContext context,
  SettingsPart? part,
  List<Widget> rows,
) {
  if (part == null) return rows;
  final headers = part._headers(S.of(context));
  var isIn = false;
  return [
    for (final row in rows)
      if (row is SettingsCategoryHeader
          ? isIn = headers.contains(row.label)
          : isIn)
        row,
  ];
}

class SettingsPartScreen extends StatelessWidget {
  final SettingsPart part;

  const SettingsPartScreen(this.part, {super.key});

  static Future<void> open(BuildContext context, SettingsPart part) =>
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => SettingsPartScreen(part)));

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(part.title(physiqueStringsOf(context)))),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Dimens.spacing16),
        child: SettingsScreen(embedded: true, part: part),
      ),
    ),
  );
}
