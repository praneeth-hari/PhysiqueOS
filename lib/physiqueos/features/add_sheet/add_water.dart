// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/calc/unit_calc.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/features/home/presentation/bloc/home_bloc.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/presentation/number_wheel.dart';
import 'package:opennutritracker/physiqueos/core/presentation/save_or_tell.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_theme.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Water in the unit the user drinks it in.
String formatWater(
  BuildContext context,
  int ml, {
  required bool usesImperialUnits,
}) => waterAmount(
  ml,
  language: Localizations.localeOf(context).toLanguageTag(),
  usesImperialUnits: usesImperialUnits,
);

/// [formatWater] outside of a page.
String waterAmount(
  int ml, {
  required String language,
  required bool usesImperialUnits,
}) {
  final number = NumberFormat('#,##0.##', language);
  if (usesImperialUnits) {
    return '${number.format(UnitCalc.mlToFlOz(ml.toDouble()).round())} fl.oz';
  }
  return ml < 1000
      ? '${number.format(ml)} ml'
      : '${number.format(ml / 1000)} L';
}

/// A wheel for how much the user just drank, what today has so far, and the
/// way back. In the steps of upstream's dialog.
class AddWater extends StatefulWidget {
  final bool usesImperialUnits;

  const AddWater({super.key, required this.usesImperialUnits});

  @override
  State<AddWater> createState() => _AddWaterState();
}

class _AddWaterState extends State<AddWater> {
  late double _selected = widget.usesImperialUnits ? 8 : 250;
  bool _busy = false;

  String _label(double value) =>
      '${value.round()} '
      '${widget.usesImperialUnits ? S.of(context).flOzUnit : S.of(context).mlLabel}';

  Future<void> _run(Future<void> Function(HomeBloc home) change) async {
    if (_busy) return;
    setState(() => _busy = true);
    await saveOrTell(context, () => change(locator<HomeBloc>()));
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _add() => _run((home) async {
    final navigator = Navigator.of(context);
    await home.addWaterIntake(
      widget.usesImperialUnits
          ? UnitCalc.flOzToMl(_selected).round()
          : _selected.round(),
    );
    if (mounted) navigator.pop();
  });

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Dimens.spacing16,
        Dimens.spacing4,
        Dimens.spacing16,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BlocBuilder<HomeBloc, HomeState>(
            bloc: locator<HomeBloc>(),
            // It reads again after each change.
            buildWhen: (_, state) => state is HomeLoadedState,
            builder: (context, state) => _today(context, l10n, state),
          ),
          NumberWheel(
            id: 'log-water-wheel',
            title: l10n.todayWater,
            showsTitle: false,
            from: widget.usesImperialUnits ? 1 : 50,
            to: widget.usesImperialUnits ? 32 : 1000,
            step: widget.usesImperialUnits ? 1 : 50,
            initial: _selected,
            label: _label,
            onChanged: (value) => setState(() => _selected = value),
          ),
          const SizedBox(height: Dimens.spacing12),
          Semantics(
            identifier: 'log-water-save',
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: PhysiqueOSColors.water,
                foregroundColor: const Color(0xFF04111F),
                minimumSize: const Size.fromHeight(54),
              ),
              onPressed: _busy ? null : _add,
              child: Text(l10n.addWater(_label(_selected))),
            ),
          ),
        ],
      ),
    );
  }

  Widget _today(BuildContext context, PhysiqueStrings l10n, HomeState state) {
    if (state is! HomeLoadedState) return const SizedBox(height: 48);
    final theme = Theme.of(context);
    String amount(int ml) =>
        formatWater(context, ml, usesImperialUnits: widget.usesImperialUnits);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: Dimens.spacing4),
              child: Text(
                [
                  amount(state.waterMlToday),
                  if (state.waterGoalMl > 0)
                    l10n.todayOfGoal(amount(state.waterGoalMl)),
                ].join(' '),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          if (state.waterMlToday > 0)
            Semantics(
              identifier: 'log-water-undo',
              child: TextButton(
                onPressed: _busy
                    ? null
                    : () => _run((home) => home.undoLastWaterIntake()),
                child: Text(l10n.addWaterUndo),
              ),
            ),
        ],
      ),
    );
  }
}
