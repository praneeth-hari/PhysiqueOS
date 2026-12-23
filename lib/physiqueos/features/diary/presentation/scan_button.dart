// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/meal_type_suggester.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/calendar_day_bloc.dart';
import 'package:opennutritracker/features/scanner/scanner_screen.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_look.dart';

/// Scans a food for the day the Diary shows, beside its title.
class ScanButton extends StatelessWidget {
  const ScanButton({super.key});

  Future<void> _scan(BuildContext context) async {
    final config = await locator<GetConfigUsecase>().getConfig();
    if (!context.mounted) return;
    await Navigator.of(context).pushNamed(
      NavigationOptions.scannerRoute,
      arguments: ScannerScreenArguments(
        locator<CalendarDayBloc>().shownDay ?? DateTime.now(),
        MealTypeSuggester.suggestFromTime(
          DateTime.now(),
          mealSharesPct: config.mealKcalSharesPct,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Semantics(
    identifier: 'diary-scan',
    container: true,
    child: DecoratedBox(
      decoration: glass(context, shape: BoxShape.circle),
      child: IconButton(
        constraints: const BoxConstraints.tightFor(width: 48, height: 48),
        tooltip: S.of(context).scanProductLabel,
        icon: const Icon(Icons.qr_code_scanner_rounded, size: 22),
        onPressed: () => _scan(context),
      ),
    ),
  );
}
